-- P4 · Checkout: Stripe columns and the transactional order functions used by
-- the place_order / stripe_webhook Edge Functions (service role only).
--
-- Loyalty ledger accounting (append-only, PRD §6.5). Balances are sums by
-- status, so moving points between statuses writes a pair of rows:
--   reserve:  redeem_reserve  -cost reserved
--   capture:  redeem_capture  -cost available  + redeem_capture +cost reserved
--   release:  redeem_release  +cost reserved
--   earn:     earn_pending    +n    pending
--   confirm:  earn_confirm    +n    available    + earn_confirm   -n   pending
--   void:     earn_void       -n    pending
-- Spendable points = available − reserved.

alter table public.profiles add column stripe_customer_id text unique;

alter table public.restaurants
  add column stripe_charges_enabled boolean not null default false,
  add column stripe_payouts_enabled boolean not null default false,
  add column stripe_details_submitted boolean not null default false;

alter table public.orders
  add column delivery_zone_id uuid references public.delivery_zones (id) on delete set null,
  add column reward_id uuid references public.rewards (id) on delete set null,
  add column reward_points int not null default 0 check (reward_points >= 0),
  add column loyalty_account_id uuid references public.loyalty_accounts (id) on delete set null,
  add column application_fee_cents int not null default 0 check (application_fee_cents >= 0),
  add column tax_calculation_id text,
  add column tax_source text not null default 'stripe' check (tax_source in ('stripe', 'estimate')),
  add column simulated_payment boolean not null default false;

-- Who may read the new restaurant columns: same as the other public ones.
grant select (stripe_charges_enabled) on public.restaurants to anon, authenticated;

-- ------------------------------------------------------------ place_order_tx
-- p: { order: {...columns}, items: [{item_id, name_snapshot, unit_price_cents,
--      quantity, line_total_cents, notes, modifiers}], }
-- Returns { order_id, short_code, existing }.
create or replace function public.place_order_tx(p jsonb)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  o jsonb := p -> 'order';
  existing record;
  new_id uuid;
  code text;
begin
  select id, short_code into existing
  from public.orders where idempotency_key = o ->> 'idempotency_key';
  if found then
    return jsonb_build_object('order_id', existing.id, 'short_code', existing.short_code, 'existing', true);
  end if;

  insert into public.orders (
    user_id, restaurant_id, location_id, mode, status, scheduled_for, promised_at,
    address_snapshot, customer_snapshot, curbside_details, instructions,
    subtotal_cents, discount_cents, delivery_fee_cents, service_fee_cents,
    other_fees_cents, tax_cents, tip_cents, total_cents,
    promotion_id, reward_id, reward_points, loyalty_account_id, delivery_zone_id,
    delivery_provider, application_fee_cents, tax_calculation_id, tax_source,
    points_earned, idempotency_key, payment_status
  ) values (
    (o ->> 'user_id')::uuid, (o ->> 'restaurant_id')::uuid, (o ->> 'location_id')::uuid,
    (o ->> 'mode')::public.fulfillment_mode, 'pending_payment',
    (o ->> 'scheduled_for')::timestamptz, (o ->> 'promised_at')::timestamptz,
    o -> 'address_snapshot', coalesce(o -> 'customer_snapshot', '{}'::jsonb),
    o -> 'curbside_details', o ->> 'instructions',
    (o ->> 'subtotal_cents')::int, (o ->> 'discount_cents')::int,
    (o ->> 'delivery_fee_cents')::int, (o ->> 'service_fee_cents')::int,
    (o ->> 'other_fees_cents')::int, (o ->> 'tax_cents')::int,
    (o ->> 'tip_cents')::int, (o ->> 'total_cents')::int,
    (o ->> 'promotion_id')::uuid, (o ->> 'reward_id')::uuid,
    coalesce((o ->> 'reward_points')::int, 0), (o ->> 'loyalty_account_id')::uuid,
    (o ->> 'delivery_zone_id')::uuid,
    (o ->> 'delivery_provider')::public.delivery_provider,
    coalesce((o ->> 'application_fee_cents')::int, 0), o ->> 'tax_calculation_id',
    coalesce(o ->> 'tax_source', 'stripe'),
    coalesce((o ->> 'points_earned')::int, 0), o ->> 'idempotency_key',
    'requires_payment'
  )
  returning id, short_code into new_id, code;

  insert into public.order_items (order_id, item_id, name_snapshot, unit_price_cents,
    quantity, line_total_cents, notes, modifiers)
  select new_id, (i ->> 'item_id')::uuid, i ->> 'name_snapshot',
    (i ->> 'unit_price_cents')::int, (i ->> 'quantity')::int,
    (i ->> 'line_total_cents')::int, i ->> 'notes', coalesce(i -> 'modifiers', '[]'::jsonb)
  from jsonb_array_elements(p -> 'items') i;

  insert into public.order_events (order_id, from_status, to_status, actor_user_id, actor_role)
  values (new_id, null, 'pending_payment', (o ->> 'user_id')::uuid, 'customer');

  -- Reserve reward points (released if payment fails or the order is cancelled).
  if (o ->> 'reward_id') is not null and coalesce((o ->> 'reward_points')::int, 0) > 0 then
    if (o ->> 'loyalty_account_id') is null then
      raise exception 'reward requires a loyalty account' using errcode = '22023';
    end if;
    if (select coalesce(available, 0) - coalesce(reserved, 0)
          from public.loyalty_balances
          where account_id = (o ->> 'loyalty_account_id')::uuid)
        < (o ->> 'reward_points')::int then
      raise exception 'not enough points' using errcode = '22023';
    end if;
    insert into public.loyalty_ledger (account_id, order_id, type, points, status, reason)
    values ((o ->> 'loyalty_account_id')::uuid, new_id, 'redeem_reserve',
      -(o ->> 'reward_points')::int, 'reserved', 'Reward reserved at checkout');
  end if;

  return jsonb_build_object('order_id', new_id, 'short_code', code, 'existing', false);
end;
$$;

-- ----------------------------------------------------------- mark_order_paid
-- Idempotent: only acts on pending_payment orders.
create or replace function public.mark_order_paid(
  p_order uuid,
  p_payment_intent text,
  p_simulated boolean default false
)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders;
begin
  select * into o from public.orders where id = p_order for update;
  if not found or o.status <> 'pending_payment' then
    return false;
  end if;

  update public.orders
     set status = 'placed',
         payment_status = 'succeeded',
         payment_intent_id = coalesce(p_payment_intent, payment_intent_id),
         simulated_payment = p_simulated
   where id = p_order;

  insert into public.order_events (order_id, from_status, to_status, actor_role, note)
  values (p_order, 'pending_payment', 'placed', 'system',
          case when p_simulated then 'Simulated payment (dev)' else null end);

  if o.promotion_id is not null then
    insert into public.promotion_redemptions (promotion_id, order_id, user_id, discount_cents)
    values (o.promotion_id, o.id, o.user_id, o.discount_cents)
    on conflict do nothing;
  end if;

  if o.loyalty_account_id is not null and o.points_earned > 0 then
    insert into public.loyalty_ledger (account_id, order_id, type, points, status, reason)
    values (o.loyalty_account_id, o.id, 'earn_pending', o.points_earned, 'pending',
            'Order #' || o.short_code);
    update public.loyalty_accounts set last_activity_at = now() where id = o.loyalty_account_id;
  end if;

  -- Receipt to the customer; new-order alert to the location's staff.
  insert into public.notifications_outbox (user_id, channel, template, payload)
  values
    (o.user_id, 'email', 'receipt', jsonb_build_object('order_id', o.id)),
    (o.user_id, 'push', 'order_placed', jsonb_build_object('order_id', o.id));
  insert into public.notifications_outbox (user_id, channel, template, payload)
  select m.user_id, 'push', 'merchant_new_order',
         jsonb_build_object('order_id', o.id, 'location_id', o.location_id)
  from public.restaurant_members m
  where m.restaurant_id = o.restaurant_id and m.active
    and (m.location_ids is null or o.location_id = any (m.location_ids));
  return true;
end;
$$;

-- ------------------------------------------------- mark_order_payment_failed
create or replace function public.mark_order_payment_failed(p_order uuid, p_reason text default null)
returns boolean
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders;
begin
  select * into o from public.orders where id = p_order for update;
  if not found or o.status <> 'pending_payment' then
    return false;
  end if;
  update public.orders set status = 'payment_failed', payment_status = 'failed' where id = p_order;
  insert into public.order_events (order_id, from_status, to_status, actor_role, note)
  values (p_order, 'pending_payment', 'payment_failed', 'system', p_reason);
  if o.reward_points > 0 and o.loyalty_account_id is not null then
    insert into public.loyalty_ledger (account_id, order_id, type, points, status, reason)
    values (o.loyalty_account_id, o.id, 'redeem_release', o.reward_points, 'reserved',
            'Payment failed');
  end if;
  return true;
end;
$$;

revoke execute on function public.place_order_tx, public.mark_order_paid,
  public.mark_order_payment_failed from public, anon, authenticated;
grant execute on function public.place_order_tx, public.mark_order_paid,
  public.mark_order_payment_failed to service_role;

-- ------------------------------------------------------------ zone_for_point
-- Cheapest active zone of a location that covers the point (null = outside).
create or replace function public.zone_for_point(p_location uuid, p_lat double precision, p_lng double precision)
returns table (id uuid, fee_cents int, min_order_cents int, extra_minutes int,
  provider public.delivery_provider)
language sql
stable
security definer
set search_path = ''
as $$
  select z.id, z.fee_cents, z.min_order_cents, z.extra_minutes, z.provider
  from public.delivery_zones z
  where z.location_id = p_location and z.active
    and extensions.st_covers(z.area, extensions.st_setsrid(extensions.st_makepoint(p_lng, p_lat), 4326)::extensions.geography)
  order by z.fee_cents, z.min_order_cents
  limit 1;
$$;
revoke execute on function public.zone_for_point from public, anon, authenticated;
grant execute on function public.zone_for_point to service_role;
