-- P5 · Order lifecycle: the state machine (PRD §7), its loyalty and
-- notification side effects, auto-cancel, refunds queue, curbside arrival.
--
--   placed ─► accepted ─► preparing ─► ready ─┬─► picked_up        (pickup/curbside)
--     │                                        └─► out_for_delivery ─► delivered
--     ├─► rejected (store) ─► refunded
--     └─► cancelled (customer, before accepted) ─► refunded
--   accepted…out_for_delivery ─► cancelled_by_store ─► refunded
--
-- Loyalty on completion: earn_confirm (+n available, −n pending) and
-- redeem_capture (−cost available, +cost reserved). On cancel: earn_void
-- (−n pending) and redeem_release (+cost reserved).

alter table public.orders
  add column cancel_reason text,
  add column arrived_at timestamptz,
  add column prep_minutes int check (prep_minutes between 1 and 240);

alter table public.refunds
  add column status text not null default 'pending' check (status in ('pending', 'succeeded', 'failed')),
  add column attempts int not null default 0,
  add column last_error text;

-- ------------------------------------------------------- allowed transitions
create or replace function public.order_transition_allowed(
  p_from public.order_status,
  p_to public.order_status,
  p_mode public.fulfillment_mode
)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select case p_from
    when 'placed' then p_to in ('accepted', 'rejected', 'cancelled', 'cancelled_by_store')
    when 'accepted' then p_to in ('preparing', 'ready', 'cancelled_by_store')
    when 'preparing' then p_to in ('ready', 'cancelled_by_store')
    when 'ready' then
      (p_to = 'picked_up' and p_mode <> 'delivery')
      or (p_to = 'out_for_delivery' and p_mode = 'delivery')
      or p_to = 'cancelled_by_store'
    when 'out_for_delivery' then p_to in ('delivered', 'cancelled_by_store')
    when 'rejected' then p_to = 'refunded'
    when 'cancelled' then p_to = 'refunded'
    when 'cancelled_by_store' then p_to = 'refunded'
    else false
  end;
$$;

-- The caller's membership role at a location (null = not a member).
create or replace function public.member_role_for(p_user uuid, p_location uuid)
returns public.member_role
language sql
stable
security definer
set search_path = ''
as $$
  select m.role
  from public.locations l
  join public.restaurant_members m on m.restaurant_id = l.restaurant_id
  where l.id = p_location and m.user_id = p_user and m.active
    and (m.location_ids is null or l.id = any (m.location_ids))
  limit 1;
$$;

-- ---------------------------------------------------------- transition_order
create or replace function public.transition_order(
  p_order uuid,
  p_to public.order_status,
  p_actor uuid default null,
  p_role public.actor_role default 'system',
  p_note text default null,
  p_prep_minutes int default null
)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders;
  done boolean;
  cancelled boolean;
begin
  select * into o from public.orders where id = p_order for update;
  if not found then
    raise exception 'order not found' using errcode = 'P0002';
  end if;
  if o.status = p_to then
    return jsonb_build_object('from', o.status, 'to', p_to, 'changed', false);
  end if;
  if not public.order_transition_allowed(o.status, p_to, o.mode) then
    raise exception 'cannot move order from % to %', o.status, p_to using errcode = '22023';
  end if;

  update public.orders set
    status = p_to,
    accepted_at = case when p_to = 'accepted' then now() else accepted_at end,
    prep_minutes = case when p_to = 'accepted' then p_prep_minutes else prep_minutes end,
    promised_at = case
      when p_to = 'accepted' and p_prep_minutes is not null then
        greatest(coalesce(scheduled_for, now()), now()) + make_interval(
          mins => p_prep_minutes + case when mode = 'delivery' then 15 else 0 end)
      else promised_at end,
    ready_at = case when p_to = 'ready' then now() else ready_at end,
    completed_at = case when p_to in ('picked_up', 'delivered') then now() else completed_at end,
    cancel_reason = case when p_to in ('rejected', 'cancelled', 'cancelled_by_store') then p_note else cancel_reason end
  where id = p_order;

  insert into public.order_events (order_id, from_status, to_status, actor_user_id, actor_role, note)
  values (p_order, o.status, p_to, p_actor, p_role, p_note);

  done := p_to in ('picked_up', 'delivered');
  cancelled := p_to in ('rejected', 'cancelled', 'cancelled_by_store');

  if o.loyalty_account_id is not null then
    if done then
      if o.points_earned > 0 then
        insert into public.loyalty_ledger (account_id, order_id, type, points, status, reason) values
          (o.loyalty_account_id, o.id, 'earn_confirm', o.points_earned, 'available', 'Order #' || o.short_code),
          (o.loyalty_account_id, o.id, 'earn_confirm', -o.points_earned, 'pending', 'Order #' || o.short_code);
      end if;
      if o.reward_points > 0 then
        insert into public.loyalty_ledger (account_id, order_id, type, points, status, reason) values
          (o.loyalty_account_id, o.id, 'redeem_capture', -o.reward_points, 'available', 'Reward used'),
          (o.loyalty_account_id, o.id, 'redeem_capture', o.reward_points, 'reserved', 'Reward used');
      end if;
      update public.loyalty_accounts set last_activity_at = now() where id = o.loyalty_account_id;
    elsif cancelled then
      if o.points_earned > 0 then
        insert into public.loyalty_ledger (account_id, order_id, type, points, status, reason)
        values (o.loyalty_account_id, o.id, 'earn_void', -o.points_earned, 'pending', 'Order cancelled');
      end if;
      if o.reward_points > 0 then
        insert into public.loyalty_ledger (account_id, order_id, type, points, status, reason)
        values (o.loyalty_account_id, o.id, 'redeem_release', o.reward_points, 'reserved', 'Order cancelled');
      end if;
    end if;
  end if;

  -- Full refund for anything the customer won't receive.
  if cancelled and o.payment_status in ('succeeded', 'partially_refunded')
     and o.total_cents - o.refunded_cents > 0 then
    insert into public.refunds (order_id, amount_cents, reason, created_by)
    values (o.id, o.total_cents - o.refunded_cents, coalesce(p_note, p_to::text), p_actor);
  end if;

  -- Customer push for each visible step; receipt/rating prompt on completion.
  if p_to <> 'refunded' and o.user_id is not null then
    insert into public.notifications_outbox (user_id, channel, template, payload)
    values (o.user_id, 'push', 'order_' || p_to::text,
            jsonb_build_object('order_id', o.id, 'short_code', o.short_code, 'note', p_note));
  end if;

  return jsonb_build_object('from', o.status, 'to', p_to, 'changed', true);
end;
$$;

-- ------------------------------------------------------------- auto-cancel
-- ASAP orders not accepted within the location's window are cancelled and
-- refunded; both sides are told. Scheduled orders get the window from
-- (scheduled_for − prep).
create or replace function public.auto_cancel_stale_orders()
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  r record;
  n int := 0;
begin
  for r in
    select o.id, o.restaurant_id, o.location_id
    from public.orders o
    join public.locations l on l.id = o.location_id
    where o.status = 'placed'
      and (
        (o.scheduled_for is null
          and coalesce(
            (select max(e.created_at) from public.order_events e
              where e.order_id = o.id and e.to_status = 'placed'
                and e.from_status is distinct from 'placed'),
            o.created_at
          ) < now() - make_interval(mins => l.auto_cancel_minutes))
        or (o.scheduled_for is not null
          and o.scheduled_for - make_interval(mins => l.default_prep_minutes)
              < now() - make_interval(mins => l.auto_cancel_minutes))
      )
    for update of o skip locked
  loop
    perform public.transition_order(r.id, 'cancelled_by_store', null, 'system',
      'The restaurant didn''t confirm your order in time');
    insert into public.notifications_outbox (user_id, channel, template, payload)
    select m.user_id, 'push', 'merchant_order_auto_cancelled',
           jsonb_build_object('order_id', r.id, 'location_id', r.location_id)
    from public.restaurant_members m
    where m.restaurant_id = r.restaurant_id and m.active and m.role in ('manager', 'owner');
    n := n + 1;
  end loop;
  return n;
end;
$$;

-- ----------------------------------------------------- refund bookkeeping
-- Called by the order_jobs worker once Stripe (or a simulated payment)
-- has refunded. Moves fully refunded cancelled orders to 'refunded'.
create or replace function public.complete_refund(p_refund uuid, p_stripe_refund text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  rf public.refunds;
  o public.orders;
  refunded int;
begin
  select * into rf from public.refunds where id = p_refund for update;
  if not found or rf.status = 'succeeded' then return; end if;
  update public.refunds set status = 'succeeded', stripe_refund_id = p_stripe_refund, last_error = null
   where id = p_refund;
  select * into o from public.orders where id = rf.order_id for update;
  refunded := least(o.total_cents, o.refunded_cents + rf.amount_cents);
  update public.orders set
    refunded_cents = refunded,
    payment_status = (case when refunded >= total_cents then 'refunded' else 'partially_refunded' end)::public.payment_status
  where id = o.id;
  if refunded >= o.total_cents and o.status in ('rejected', 'cancelled', 'cancelled_by_store') then
    perform public.transition_order(o.id, 'refunded', null, 'system', null);
  end if;
  if o.user_id is not null then
    insert into public.notifications_outbox (user_id, channel, template, payload)
    values (o.user_id, 'email', 'refund', jsonb_build_object('order_id', o.id, 'amount_cents', rf.amount_cents));
  end if;
end;
$$;

-- ---------------------------------------------------------------- curbside
create or replace function public.mark_arrived(p_order uuid, p_user uuid, p_spot text default null)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders;
begin
  select * into o from public.orders where id = p_order and user_id = p_user for update;
  if not found or o.mode = 'delivery'
     or o.status not in ('placed', 'accepted', 'preparing', 'ready') then
    return false;
  end if;
  update public.orders set
    arrived_at = coalesce(arrived_at, now()),
    curbside_details = coalesce(curbside_details, '{}'::jsonb)
      || jsonb_strip_nulls(jsonb_build_object('spot', p_spot, 'arrived_at', now()))
  where id = p_order;
  insert into public.order_events (order_id, from_status, to_status, actor_user_id, actor_role, note)
  values (p_order, o.status, o.status, p_user, 'customer', 'Customer arrived');
  insert into public.notifications_outbox (user_id, channel, template, payload)
  select m.user_id, 'push', 'merchant_customer_arrived',
         jsonb_build_object('order_id', o.id, 'location_id', o.location_id, 'spot', p_spot)
  from public.restaurant_members m
  where m.restaurant_id = o.restaurant_id and m.active
    and (m.location_ids is null or o.location_id = any (m.location_ids));
  return true;
end;
$$;

revoke execute on function public.transition_order, public.auto_cancel_stale_orders,
  public.complete_refund, public.mark_arrived, public.member_role_for
  from public, anon, authenticated;
grant execute on function public.transition_order, public.auto_cancel_stale_orders,
  public.complete_refund, public.mark_arrived, public.member_role_for to service_role;

-- Device tokens: each user manages their own.
grant select, insert, update, delete on public.devices to authenticated;

-- Every minute: cancel unaccepted orders (pure SQL, no secrets needed).
select cron.schedule('auto-cancel-stale-orders', '* * * * *', $$select public.auto_cancel_stale_orders()$$);

-- Live tracker also reads the refunds/arrival fields from orders (already in
-- the realtime publication).

-- ------------------------------------------------------------ outbox claim
-- Leases up to p_limit queued messages to one worker (2-minute lease), so
-- overlapping cron runs never double-send.
create or replace function public.claim_outbox(p_limit int default 50)
returns setof public.notifications_outbox
language sql
security definer
set search_path = ''
as $$
  update public.notifications_outbox n
     set attempts = n.attempts + 1, updated_at = now()
   where n.id in (
     select id from public.notifications_outbox
      where status = 'queued' and attempts < 5
        and (attempts = 0 or updated_at < now() - interval '2 minutes')
      order by created_at
      limit p_limit
      for update skip locked
   )
  returning n.*;
$$;
revoke execute on function public.claim_outbox from public, anon, authenticated;
grant execute on function public.claim_outbox to service_role;

-- ------------------------------------------------------ order_jobs schedule
-- Calls the order_jobs Edge Function every minute (refunds + notifications).
-- Inert until the two Vault secrets exist (set once per project; see
-- docs/DECISIONS.md → P5), so no secret ever lives in a migration.
create extension if not exists pg_net with schema extensions;

select cron.schedule(
  'order-jobs',
  '* * * * *',
  $job$
  select net.http_post(
    url := (select decrypted_secret from vault.decrypted_secrets where name = 'project_url')
           || '/functions/v1/order_jobs',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', (select decrypted_secret from vault.decrypted_secrets where name = 'cron_secret')
    ),
    body := '{}'::jsonb
  )
  where exists (select 1 from vault.decrypted_secrets where name = 'cron_secret')
    and exists (select 1 from vault.decrypted_secrets where name = 'project_url');
  $job$
);
