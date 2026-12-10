-- P8 · Loyalty (PRD §6): refunds, tiers with grace, expiry, birthday,
-- referrals, bonus events, fraud guards, manual adjust, liability,
-- templates. Every point change is a loyalty_ledger row written here.

-- ------------------------------------------------------------- columns
alter table public.profiles
  add column if not exists birthday_set_at timestamptz;

alter table public.loyalty_programs
  add column if not exists earn_cap_per_day int not null default 0 check (earn_cap_per_day >= 0),
  add column if not exists first_order_bonus int not null default 0 check (first_order_bonus >= 0),
  add column if not exists template text;

alter table public.loyalty_accounts
  add column if not exists tier_grace_until timestamptz,
  add column if not exists flagged_at timestamptz,
  add column if not exists flag_reason text;

alter table public.orders
  add column if not exists points_reversed int not null default 0 check (points_reversed >= 0),
  add column if not exists card_fingerprint text;
create index if not exists orders_card_fingerprint_idx on public.orders (card_fingerprint)
  where card_fingerprint is not null;

-- Birthday changes restart the 30-day qualifying clock (anti-abuse).
create or replace function public.stamp_birthday()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if tg_op = 'INSERT' then
    if new.birthday is not null then new.birthday_set_at := now(); end if;
  elsif new.birthday is distinct from old.birthday then
    new.birthday_set_at := case when new.birthday is null then null else now() end;
  end if;
  return new;
end;
$$;
create trigger profiles_birthday_stamp before insert or update of birthday on public.profiles
  for each row execute function public.stamp_birthday();

-- ------------------------------------------------------------- tables
create table public.loyalty_bonus_events (
  id uuid primary key default gen_random_uuid(),
  program_id uuid not null references public.loyalty_programs (id) on delete cascade,
  name text not null,
  kind text not null check (kind in ('multiplier', 'item')),
  multiplier numeric(4, 2) not null default 2 check (multiplier >= 1 and multiplier <= 10),
  item_id uuid references public.items (id) on delete cascade,
  points int not null default 0 check (points >= 0),
  starts_at timestamptz not null,
  ends_at timestamptz not null,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (ends_at > starts_at),
  check (kind <> 'item' or (item_id is not null and points > 0))
);
create index loyalty_bonus_events_program_idx on public.loyalty_bonus_events (program_id, starts_at);

create table public.referral_claims (
  id uuid primary key default gen_random_uuid(),
  program_id uuid not null references public.loyalty_programs (id) on delete cascade,
  referrer_account_id uuid not null references public.loyalty_accounts (id) on delete cascade,
  referee_account_id uuid not null unique references public.loyalty_accounts (id) on delete cascade,
  status text not null default 'pending' check (status in ('pending', 'rewarded', 'rejected')),
  reason text,
  order_id uuid references public.orders (id) on delete set null,
  created_at timestamptz not null default now(),
  decided_at timestamptz
);
create index referral_claims_referrer_idx on public.referral_claims (referrer_account_id);

alter table public.loyalty_bonus_events enable row level security;
alter table public.referral_claims enable row level security;

create policy loyalty_bonus_events_select on public.loyalty_bonus_events
  for select to anon, authenticated
  using ((active and public.is_live_restaurant(public.program_restaurant(program_id)))
         or public.is_member(public.program_restaurant(program_id)));
create policy loyalty_bonus_events_write on public.loyalty_bonus_events
  for all to authenticated
  using (public.is_member(public.program_restaurant(program_id), 'manager'))
  with check (public.is_member(public.program_restaurant(program_id), 'manager'));

create policy referral_claims_select on public.referral_claims
  for select to authenticated
  using (public.owns_account(referrer_account_id) or public.owns_account(referee_account_id)
         or public.is_member(public.program_restaurant(program_id), 'manager'));

-- Every account a phone has been signed in to. devices is one row per
-- token (it moves to whoever signs in last), so referral checks use this.
create table public.device_sightings (
  fcm_token text not null,
  user_id uuid not null references auth.users (id) on delete cascade,
  first_seen_at timestamptz not null default now(),
  primary key (fcm_token, user_id)
);
alter table public.device_sightings enable row level security;
-- No policies: server-side only.

create or replace function public.record_device_sighting()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  insert into public.device_sightings (fcm_token, user_id) values (new.fcm_token, new.user_id)
  on conflict do nothing;
  return null;
end;
$$;
create trigger devices_sighting after insert or update of user_id, fcm_token on public.devices
  for each row execute function public.record_device_sighting();
insert into public.device_sightings (fcm_token, user_id)
select fcm_token, user_id from public.devices on conflict do nothing;

-- ------------------------------------------------------------- helpers
create or replace function public.loyalty_spendable(p_account uuid)
returns int
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(sum(points) filter (where status = 'available'), 0)::int
       + coalesce(sum(points) filter (where status = 'reserved'), 0)::int
    from public.loyalty_ledger where account_id = p_account;
$$;

-- Queue a loyalty notice (push and/or email) for the account's owner.
create or replace function public.loyalty_notify(
  p_account uuid, p_template text, p_payload jsonb, p_channels public.notification_channel[]
)
returns void
language sql
security definer
set search_path = ''
as $$
  insert into public.notifications_outbox (user_id, channel, template, payload)
  select a.user_id, ch, p_template,
         p_payload || jsonb_build_object('account_id', a.id, 'program_name', p.name, 'restaurant_name', r.name)
    from public.loyalty_accounts a
    join public.loyalty_programs p on p.id = a.program_id
    join public.restaurants r on r.id = p.restaurant_id
    cross join unnest(p_channels) ch
   where a.id = p_account;
$$;

-- Points that count toward tiers: earned in the last 12 months (net of
-- refund reversals). Birthday gifts and manual adjustments don't count.
create or replace function public.loyalty_qualifying_points(p_account uuid)
returns int
language sql
stable
security definer
set search_path = ''
as $$
  select greatest(0, coalesce(sum(points), 0))::int
    from public.loyalty_ledger
   where account_id = p_account
     and status = 'available'
     and created_at > now() - interval '12 months'
     and ((type in ('earn_confirm', 'bonus', 'referral') and points > 0) or type = 'earn_void');
$$;

-- --------------------------------------------------------------- tiers
-- Upgrades are immediate. Downgrades (monthly run) get a 30-day grace
-- notice first and happen on a later run if still below.
create or replace function public.loyalty_evaluate_tier(p_account uuid, p_allow_downgrade boolean default false)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  a public.loyalty_accounts;
  cur_threshold int;
  target public.loyalty_tiers;
  pts int;
begin
  select * into a from public.loyalty_accounts where id = p_account for update;
  if not found then return null; end if;
  pts := public.loyalty_qualifying_points(p_account);
  select * into target from public.loyalty_tiers
   where program_id = a.program_id and threshold_points <= pts
   order by threshold_points desc limit 1;
  if target.id is null then return a.tier_id; end if;
  select threshold_points into cur_threshold from public.loyalty_tiers where id = a.tier_id;

  if a.tier_id is null or target.threshold_points > cur_threshold then
    update public.loyalty_accounts set tier_id = target.id, tier_grace_until = null, updated_at = now()
     where id = p_account;
    if a.tier_id is not null then
      perform public.loyalty_notify(p_account, 'loyalty_tier_up',
        jsonb_build_object('tier', target.name), array['push']::public.notification_channel[]);
    end if;
    return target.id;
  elsif target.threshold_points < cur_threshold then
    if not p_allow_downgrade then
      return a.tier_id;
    elsif a.tier_grace_until is null then
      update public.loyalty_accounts set tier_grace_until = now() + interval '30 days', updated_at = now()
       where id = p_account;
      perform public.loyalty_notify(p_account, 'loyalty_tier_grace',
        jsonb_build_object('tier', (select name from public.loyalty_tiers where id = a.tier_id),
                           'until', (now() + interval '30 days')::date),
        array['push', 'email']::public.notification_channel[]);
      return a.tier_id;
    elsif a.tier_grace_until <= now() then
      update public.loyalty_accounts set tier_id = target.id, tier_grace_until = null, updated_at = now()
       where id = p_account;
      perform public.loyalty_notify(p_account, 'loyalty_tier_down',
        jsonb_build_object('tier', target.name), array['push']::public.notification_channel[]);
      return target.id;
    end if;
    return a.tier_id;
  else
    if a.tier_grace_until is not null then
      update public.loyalty_accounts set tier_grace_until = null, updated_at = now() where id = p_account;
    end if;
    return a.tier_id;
  end if;
end;
$$;

-- New available points may upgrade the tier at once.
create or replace function public.loyalty_after_ledger()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  n int;
  rid uuid;
begin
  if new.status = 'available' and new.points > 0 and new.type in ('earn_confirm', 'bonus', 'referral') then
    perform public.loyalty_evaluate_tier(new.account_id);
  end if;
  -- Fraud guard: unusual redemption velocity pauses rewards on the account.
  if new.type = 'redeem_reserve' then
    select count(*) into n from public.loyalty_ledger
     where account_id = new.account_id and type = 'redeem_reserve' and created_at > now() - interval '24 hours';
    if n >= 4 then
      update public.loyalty_accounts
         set flagged_at = coalesce(flagged_at, now()),
             flag_reason = coalesce(flag_reason, 'Unusual redemption velocity (' || n || ' rewards in 24 h)')
       where id = new.account_id and flagged_at is null;
      if found then
        select public.program_restaurant(public.account_program(new.account_id)) into rid;
        insert into public.audit_log (restaurant_id, action, entity, entity_id, after)
        values (rid, 'loyalty.flagged', 'loyalty_account', new.account_id,
                jsonb_build_object('reason', 'redemption velocity', 'count', n));
      end if;
    end if;
  end if;
  return null;
end;
$$;
create trigger loyalty_ledger_after_insert after insert on public.loyalty_ledger
  for each row execute function public.loyalty_after_ledger();

-- ------------------------------------------------------------- refunds
-- Partial refunds reverse points proportionally (pending before the order
-- completes, available after). orders.points_earned stays the net figure,
-- so completion and cancellation keep working on what's left.
create or replace function public.loyalty_on_refund()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  gross int := new.points_earned + new.points_reversed;
  target int;
  delta int;
  done boolean := new.status in ('picked_up', 'delivered');
begin
  if new.loyalty_account_id is null or gross = 0 or new.refunded_cents <= old.refunded_cents
     or new.status in ('rejected', 'cancelled', 'cancelled_by_store', 'pending_payment', 'payment_failed') then
    return null;
  end if;
  target := case when new.refunded_cents >= new.total_cents then gross
                 else floor(gross::numeric * new.refunded_cents / greatest(new.total_cents, 1))::int end;
  delta := least(target - new.points_reversed, new.points_earned);
  if delta <= 0 then return null; end if;
  insert into public.loyalty_ledger (account_id, order_id, type, points, status, reason)
  values (new.loyalty_account_id, new.id, 'earn_void', -delta,
          case when done then 'available'::public.ledger_status else 'pending'::public.ledger_status end,
          'Refund on order #' || new.short_code);
  update public.orders set points_earned = points_earned - delta, points_reversed = points_reversed + delta
   where id = new.id;
  return null;
end;
$$;
create trigger orders_loyalty_refund after update of refunded_cents on public.orders
  for each row execute function public.loyalty_on_refund();

-- ------------------------------------------------- completion bonuses
-- First-order bonus and referral payout after a completed order.
create or replace function public.loyalty_on_completed()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  p public.loyalty_programs;
  c public.referral_claims;
  first_done boolean;
  referrer_user uuid;
  v_reason text;
begin
  if new.loyalty_account_id is null or new.status not in ('picked_up', 'delivered')
     or old.status in ('picked_up', 'delivered') then
    return null;
  end if;
  select pr.* into p from public.loyalty_programs pr
    join public.loyalty_accounts a on a.program_id = pr.id where a.id = new.loyalty_account_id;
  first_done := not exists (
    select 1 from public.orders o where o.loyalty_account_id = new.loyalty_account_id
       and o.id <> new.id and o.status in ('picked_up', 'delivered'));

  if first_done and p.first_order_bonus > 0 and p.active then
    insert into public.loyalty_ledger (account_id, order_id, type, points, status, reason)
    values (new.loyalty_account_id, new.id, 'bonus', p.first_order_bonus, 'available', 'First order bonus');
  end if;

  select * into c from public.referral_claims
   where referee_account_id = new.loyalty_account_id and status = 'pending' for update;
  if c.id is not null and p.active
     and new.subtotal_cents - new.discount_cents >= p.referral_min_order_cents then
    select user_id into referrer_user from public.loyalty_accounts where id = c.referrer_account_id;
    -- One per payment card: the friend's card can't be the referrer's, or
    -- one that already earned a referral.
    if new.card_fingerprint is not null and (
         exists (select 1 from public.orders o where o.user_id = referrer_user
                   and o.card_fingerprint = new.card_fingerprint)
         or exists (select 1 from public.referral_claims rc
                      join public.orders o on o.id = rc.order_id
                     where rc.status = 'rewarded' and rc.program_id = c.program_id
                       and o.card_fingerprint = new.card_fingerprint)) then
      v_reason := 'Same payment card as an earlier referral';
    end if;
    if v_reason is not null then
      update public.referral_claims set status = 'rejected', reason = v_reason, order_id = new.id, decided_at = now()
       where id = c.id;
    else
      if p.referral_points_referee > 0 then
        insert into public.loyalty_ledger (account_id, order_id, type, points, status, reason)
        values (c.referee_account_id, new.id, 'referral', p.referral_points_referee, 'available', 'Welcome bonus from a friend');
      end if;
      if p.referral_points_referrer > 0 then
        insert into public.loyalty_ledger (account_id, order_id, type, points, status, reason)
        values (c.referrer_account_id, new.id, 'referral', p.referral_points_referrer, 'available', 'A friend placed their first order');
        perform public.loyalty_notify(c.referrer_account_id, 'loyalty_referral_reward',
          jsonb_build_object('points', p.referral_points_referrer), array['push']::public.notification_channel[]);
      end if;
      update public.referral_claims set status = 'rewarded', order_id = new.id, decided_at = now() where id = c.id;
    end if;
  end if;
  return null;
end;
$$;
create trigger orders_loyalty_completed after update of status on public.orders
  for each row execute function public.loyalty_on_completed();

-- ----------------------------------------------------------- referrals
create or replace function public.apply_referral_code(p_program uuid, p_code text)
returns text
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := auth.uid();
  p public.loyalty_programs;
  me public.loyalty_accounts;
  them public.loyalty_accounts;
begin
  if uid is null then raise exception 'Sign in to use a referral code.' using errcode = '42501'; end if;
  select * into p from public.loyalty_programs where id = p_program and active;
  if not found or (p.referral_points_referee = 0 and p.referral_points_referrer = 0) then
    raise exception 'Referrals aren''t on here right now.' using errcode = '22023';
  end if;
  select * into them from public.loyalty_accounts
   where program_id = p_program and referral_code = upper(trim(p_code));
  if not found then
    raise exception 'That code doesn''t match anyone here. Check it and try again.' using errcode = '22023';
  end if;
  if them.user_id = uid then
    raise exception 'You can''t use your own code.' using errcode = '22023';
  end if;
  insert into public.loyalty_accounts (program_id, user_id) values (p_program, uid)
  on conflict (program_id, user_id) do nothing;
  select * into me from public.loyalty_accounts where program_id = p_program and user_id = uid for update;
  if me.referred_by is not null or exists (select 1 from public.referral_claims where referee_account_id = me.id) then
    raise exception 'You''ve already used a referral code here.' using errcode = '22023';
  end if;
  if exists (select 1 from public.orders o where o.user_id = uid
               and o.restaurant_id = p.restaurant_id
               and o.status not in ('pending_payment', 'payment_failed')) then
    raise exception 'Referral codes are for first orders.' using errcode = '22023';
  end if;
  -- One per device: a phone both accounts have signed in on doesn't count.
  if exists (select 1 from public.device_sightings d1 join public.device_sightings d2 on d1.fcm_token = d2.fcm_token
              where d1.user_id = them.user_id and d2.user_id = uid) then
    raise exception 'This code can''t be used on this device.' using errcode = '22023';
  end if;
  update public.loyalty_accounts set referred_by = them.id, updated_at = now() where id = me.id;
  insert into public.referral_claims (program_id, referrer_account_id, referee_account_id)
  values (p_program, them.id, me.id);
  return 'pending';
end;
$$;

-- ----------------------------------------------------- manager tools
create or replace function public.loyalty_adjust(p_account uuid, p_points int, p_reason text)
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  rid uuid := public.program_restaurant(public.account_program(p_account));
  bal int;
begin
  if rid is null or not public.is_member(rid, 'manager') then
    raise exception 'Only a manager can adjust points.' using errcode = '42501';
  end if;
  if p_points = 0 or abs(p_points) > 100000 then
    raise exception 'Enter a points amount between 1 and 100,000.' using errcode = '22023';
  end if;
  if coalesce(trim(p_reason), '') = '' then
    raise exception 'Add a reason so your team knows why.' using errcode = '22023';
  end if;
  perform 1 from public.loyalty_accounts where id = p_account for update;
  bal := public.loyalty_spendable(p_account);
  if bal + p_points < 0 then
    raise exception 'That would take the balance below zero (they have % points).', bal using errcode = '22023';
  end if;
  insert into public.loyalty_ledger (account_id, type, points, status, reason, created_by)
  values (p_account, 'adjust', p_points, 'available', trim(p_reason), auth.uid());
  insert into public.audit_log (restaurant_id, actor_user_id, action, entity, entity_id, after)
  values (rid, auth.uid(), 'loyalty.adjust', 'loyalty_account', p_account,
          jsonb_build_object('points', p_points, 'reason', trim(p_reason)));
  return bal + p_points;
end;
$$;

create or replace function public.loyalty_clear_flag(p_account uuid)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  rid uuid := public.program_restaurant(public.account_program(p_account));
begin
  if rid is null or not public.is_member(rid, 'manager') then
    raise exception 'Only a manager can do that.' using errcode = '42501';
  end if;
  update public.loyalty_accounts set flagged_at = null, flag_reason = null, updated_at = now() where id = p_account;
  insert into public.audit_log (restaurant_id, actor_user_id, action, entity, entity_id)
  values (rid, auth.uid(), 'loyalty.unflag', 'loyalty_account', p_account);
end;
$$;

-- Members for the merchant (search by name, email or phone).
create or replace function public.loyalty_members(p_restaurant uuid, p_search text default null, p_limit int default 50)
returns table (
  account_id uuid, user_id uuid, name text, email text, phone text, tier text,
  available int, pending int, last_activity_at timestamptz, flagged_at timestamptz, flag_reason text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.is_member(p_restaurant, 'manager') then
    raise exception 'Only a manager can see members.' using errcode = '42501';
  end if;
  return query
  select a.id, a.user_id, pr.full_name, coalesce(pr.email, u.email::text), pr.phone, t.name,
         coalesce(b.available, 0) - coalesce(b.reserved, 0), coalesce(b.pending, 0),
         a.last_activity_at, a.flagged_at, a.flag_reason
    from public.loyalty_accounts a
    join public.loyalty_programs p on p.id = a.program_id and p.restaurant_id = p_restaurant
    left join public.profiles pr on pr.id = a.user_id
    left join auth.users u on u.id = a.user_id
    left join public.loyalty_tiers t on t.id = a.tier_id
    left join public.loyalty_balances b on b.account_id = a.id
   where p_search is null or trim(p_search) = ''
      or pr.full_name ilike '%' || trim(p_search) || '%'
      or coalesce(pr.email, u.email::text) ilike '%' || trim(p_search) || '%'
      or pr.phone ilike '%' || trim(p_search) || '%'
      or a.referral_code = upper(trim(p_search))
   order by a.flagged_at desc nulls last, a.last_activity_at desc
   limit least(greatest(p_limit, 1), 200);
end;
$$;

-- Outstanding points and what they're worth (PRD §6.5).
create or replace function public.loyalty_liability(p_restaurant uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  p public.loyalty_programs;
  v_out jsonb;
begin
  if not public.is_member(p_restaurant, 'manager') then
    raise exception 'Only a manager can see this.' using errcode = '42501';
  end if;
  select * into p from public.loyalty_programs where restaurant_id = p_restaurant;
  if not found then return null; end if;
  select jsonb_build_object(
    'members', (select count(*) from public.loyalty_accounts where program_id = p.id),
    'available', coalesce(sum(b.available - b.reserved), 0),
    'pending', coalesce(sum(b.pending), 0),
    'reserved', coalesce(sum(b.reserved), 0),
    'value_cents', floor(coalesce(sum(b.available - b.reserved), 0)::numeric * p.point_value_millicents / 1000),
    'flagged', (select count(*) from public.loyalty_accounts where program_id = p.id and flagged_at is not null),
    'earned_30d', (select coalesce(sum(l.points), 0) from public.loyalty_ledger l
                     join public.loyalty_accounts a on a.id = l.account_id
                    where a.program_id = p.id and l.status = 'available' and l.points > 0
                      and l.type in ('earn_confirm', 'bonus', 'referral', 'birthday')
                      and l.created_at > now() - interval '30 days'),
    'redeemed_30d', (select coalesce(-sum(l.points), 0) from public.loyalty_ledger l
                       join public.loyalty_accounts a on a.id = l.account_id
                      where a.program_id = p.id and l.status = 'available' and l.type = 'redeem_capture'
                        and l.created_at > now() - interval '30 days'),
    'expiring_30d', case when p.expiry_policy = 'inactivity' then
        (select coalesce(sum(greatest(b2.available - b2.reserved, 0)), 0) from public.loyalty_accounts a
           join public.loyalty_balances b2 on b2.account_id = a.id
          where a.program_id = p.id
            and a.last_activity_at + make_interval(months => p.expiry_months) < now() + interval '30 days')
      else null end,
    'tiers', (select coalesce(jsonb_agg(jsonb_build_object('name', t.name, 'members',
                (select count(*) from public.loyalty_accounts a where a.tier_id = t.id)) order by t.threshold_points), '[]'::jsonb)
                from public.loyalty_tiers t where t.program_id = p.id)
  ) into v_out
  from public.loyalty_balances b where b.program_id = p.id;
  return v_out;
end;
$$;

-- Start from a template: program numbers and tiers; rewards only when
-- the catalog is empty (never deletes a reward customers may be saving for).
create or replace function public.apply_loyalty_template(p_restaurant uuid, p_template text)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  pid uuid;
  ppd numeric := case p_template when 'generous' then 15 else 10 end;
  acct uuid;
begin
  if not public.is_member(p_restaurant, 'manager') then
    raise exception 'Only a manager can change loyalty.' using errcode = '42501';
  end if;
  if p_template not in ('classic', 'generous', 'simple') then
    raise exception 'Unknown template.' using errcode = '22023';
  end if;
  insert into public.loyalty_programs (restaurant_id) values (p_restaurant)
  on conflict (restaurant_id) do nothing;
  update public.loyalty_programs set
    points_per_dollar = ppd,
    expiry_policy = 'inactivity',
    expiry_months = 12,
    max_rewards_per_order = 1,
    referral_points_referrer = case p_template when 'simple' then 0 else 250 end,
    referral_points_referee = case p_template when 'simple' then 0 else 250 end,
    referral_min_order_cents = 1500,
    first_order_bonus = case p_template when 'generous' then 250 when 'classic' then 100 else 0 end,
    template = p_template,
    updated_at = now()
  where restaurant_id = p_restaurant
  returning id into pid;

  update public.loyalty_accounts set tier_id = null where program_id = pid;
  delete from public.loyalty_tiers where program_id = pid;
  insert into public.loyalty_tiers (program_id, name, threshold_points, multiplier, position, benefits)
  select pid, t.name, t.threshold, t.mult, t.pos, t.benefits
    from (values
      ('Member', 0, 1.0, 0, '[]'::jsonb),
      ('Silver', 1500, case p_template when 'generous' then 1.25 else 1.1 end, 1, '["Bonus points on every order"]'::jsonb),
      ('Gold', 4000, case p_template when 'generous' then 1.5 else 1.25 end, 2, '["More bonus points", "Gold-only rewards"]'::jsonb)
    ) as t(name, threshold, mult, pos, benefits)
   where p_template <> 'simple' or t.pos = 0;

  if not exists (select 1 from public.rewards where program_id = pid) then
    insert into public.rewards (program_id, name, description, points_cost, type, value)
    select pid, r.name, r.descr, r.cost, r.kind::public.reward_type, r.val
      from (values
        ('$5 off', 'Five dollars off any order.', case p_template when 'generous' then 400 when 'simple' then 750 else 500 end, 'amount_off', 500),
        ('Free delivery', 'We cover the delivery fee.', case p_template when 'generous' then 300 else 400 end, 'free_delivery', 0),
        ('$10 off', 'Ten dollars off any order.', case p_template when 'generous' then 750 when 'simple' then 1400 else 900 end, 'amount_off', 1000)
      ) as r(name, descr, cost, kind, val)
     where p_template <> 'simple' or r.kind = 'amount_off';
  end if;

  for acct in select id from public.loyalty_accounts where program_id = pid loop
    perform public.loyalty_evaluate_tier(acct);
  end loop;
  insert into public.audit_log (restaurant_id, actor_user_id, action, entity, entity_id, after)
  values (p_restaurant, auth.uid(), 'loyalty.template', 'loyalty_program', pid,
          jsonb_build_object('template', p_template));
  return pid;
end;
$$;

-- New members start in the entry tier.
create or replace function public.loyalty_default_tier()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.tier_id is null then
    select id into new.tier_id from public.loyalty_tiers
     where program_id = new.program_id order by threshold_points limit 1;
  end if;
  return new;
end;
$$;
create trigger loyalty_accounts_default_tier before insert on public.loyalty_accounts
  for each row execute function public.loyalty_default_tier();

-- --------------------------------------------------------------- jobs
-- Daily: expiry (inactivity or FIFO batches), birthday gifts and their
-- 7-day window, and 30/7-day expiry notices.
create or replace function public.loyalty_daily()
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  r record;
  n_expired int := 0;
  n_birthday int := 0;
  n_notices int := 0;
  due int;
  spend int;
  today date := (now() at time zone 'America/New_York')::date;
begin
  -- Inactivity: everything goes after N months without earning or redeeming.
  for r in
    select a.id, p.expiry_months from public.loyalty_accounts a
      join public.loyalty_programs p on p.id = a.program_id
     where p.expiry_policy = 'inactivity'
       and a.last_activity_at < now() - make_interval(months => p.expiry_months)
  loop
    spend := public.loyalty_spendable(r.id);
    if spend > 0 then
      insert into public.loyalty_ledger (account_id, type, points, status, reason)
      values (r.id, 'expire', -spend, 'available', 'Expired after ' || r.expiry_months || ' months without activity');
      n_expired := n_expired + 1;
    end if;
  end loop;

  -- Rolling: each batch expires N months after it was earned (FIFO: what
  -- was spent or expired before counts against the oldest batches).
  for r in
    select a.id, p.expiry_months from public.loyalty_accounts a
      join public.loyalty_programs p on p.id = a.program_id
     where p.expiry_policy = 'rolling'
  loop
    select greatest(0,
             coalesce(sum(points) filter (where points > 0 and created_at < now() - make_interval(months => r.expiry_months)), 0)
           + coalesce(sum(points) filter (where points < 0), 0))::int
      into due
      from public.loyalty_ledger where account_id = r.id and status = 'available';
    due := least(due, public.loyalty_spendable(r.id));
    if due > 0 then
      insert into public.loyalty_ledger (account_id, type, points, status, reason)
      values (r.id, 'expire', -due, 'available', 'Points earned over ' || r.expiry_months || ' months ago');
      n_expired := n_expired + 1;
    end if;
  end loop;

  -- Unused birthday gifts lapse after their 7 days.
  for r in
    select l.id, l.account_id, l.points, l.created_at from public.loyalty_ledger l
     where l.type = 'birthday' and l.expires_at < now()
       and not exists (select 1 from public.loyalty_ledger x where x.account_id = l.account_id
                         and x.created_at >= l.created_at
                         and (x.type in ('redeem_reserve', 'redeem_capture')
                              or (x.type = 'expire' and x.reason = 'Birthday gift ended')))
  loop
    spend := least(r.points, public.loyalty_spendable(r.account_id));
    if spend > 0 then
      insert into public.loyalty_ledger (account_id, type, points, status, reason)
      values (r.account_id, 'expire', -spend, 'available', 'Birthday gift ended');
    end if;
  end loop;

  -- Birthday gifts: birthday on file 30+ days, once a year.
  for r in
    select a.id, rw.points_cost, rw.name from public.loyalty_accounts a
      join public.loyalty_programs p on p.id = a.program_id and p.active
      join public.rewards rw on rw.id = p.birthday_reward_id and rw.active
      join public.profiles pr on pr.id = a.user_id
     where pr.birthday is not null
       and pr.birthday_set_at <= now() - interval '30 days'
       and (to_char(pr.birthday, 'MM-DD') = to_char(today, 'MM-DD')
            or (to_char(pr.birthday, 'MM-DD') = '02-29' and to_char(today, 'MM-DD') = '02-28'
                and not (extract(year from today)::int % 4 = 0
                         and (extract(year from today)::int % 100 <> 0 or extract(year from today)::int % 400 = 0))))
       and not exists (select 1 from public.loyalty_ledger l where l.account_id = a.id
                         and l.type = 'birthday' and l.created_at > now() - interval '300 days')
  loop
    insert into public.loyalty_ledger (account_id, type, points, status, reason, expires_at)
    values (r.id, 'birthday', r.points_cost, 'available', 'Happy birthday! ' || r.name, now() + interval '7 days');
    perform public.loyalty_notify(r.id, 'loyalty_birthday', jsonb_build_object('reward', r.name),
      array['push', 'email']::public.notification_channel[]);
    n_birthday := n_birthday + 1;
  end loop;

  -- Heads-up 30 and 7 days before inactivity expiry.
  for r in
    select a.id, (a.last_activity_at + make_interval(months => p.expiry_months))::date - today as days_left
      from public.loyalty_accounts a
      join public.loyalty_programs p on p.id = a.program_id and p.expiry_policy = 'inactivity'
     where (a.last_activity_at + make_interval(months => p.expiry_months))::date - today in (30, 7)
  loop
    spend := public.loyalty_spendable(r.id);
    if spend > 0 and not exists (
      select 1 from public.notifications_outbox o
       where o.template = 'loyalty_points_expiring' and o.payload ->> 'account_id' = r.id::text
         and o.created_at > now() - interval '2 days') then
      perform public.loyalty_notify(r.id, 'loyalty_points_expiring',
        jsonb_build_object('points', spend, 'days', r.days_left), array['push', 'email']::public.notification_channel[]);
      n_notices := n_notices + 1;
    end if;
  end loop;

  return jsonb_build_object('expired', n_expired, 'birthdays', n_birthday, 'notices', n_notices);
end;
$$;

-- Monthly: tier review, including downgrades (with grace).
create or replace function public.loyalty_monthly()
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  acct uuid;
  n int := 0;
begin
  for acct in select id from public.loyalty_accounts loop
    perform public.loyalty_evaluate_tier(acct, true);
    n := n + 1;
  end loop;
  return n;
end;
$$;

-- --------------------------------------------------------------- grants
revoke execute on function
  public.loyalty_spendable, public.loyalty_notify, public.loyalty_qualifying_points,
  public.loyalty_evaluate_tier, public.loyalty_daily, public.loyalty_monthly,
  public.apply_referral_code, public.loyalty_adjust, public.loyalty_clear_flag,
  public.loyalty_members, public.loyalty_liability, public.apply_loyalty_template
  from public, anon;
revoke execute on function
  public.loyalty_spendable, public.loyalty_notify, public.loyalty_qualifying_points,
  public.loyalty_evaluate_tier, public.loyalty_daily, public.loyalty_monthly
  from authenticated;
grant execute on function
  public.apply_referral_code, public.loyalty_adjust, public.loyalty_clear_flag,
  public.loyalty_members, public.loyalty_liability, public.apply_loyalty_template
  to authenticated;

select cron.schedule('loyalty-daily', '0 10 * * *', $job$ select public.loyalty_daily() $job$);
select cron.schedule('loyalty-monthly', '0 11 1 * *', $job$ select public.loyalty_monthly() $job$);
