-- P9 · Customers (CRM-lite), reviews, support, reports, staff & audit,
-- platform admin (PRD §5.8–5.11, §9). Reports aggregate in SQL, never on
-- the client.

-- ================================================================ helpers

-- Orders that count as real sales (paid or pay-at-store, not failed).
create or replace function public.is_valid_order(s public.order_status)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select s not in ('pending_payment', 'payment_failed');
$$;

create or replace function public.is_cancelled_order(s public.order_status)
returns boolean
language sql
immutable
set search_path = ''
as $$
  select s in ('rejected', 'cancelled', 'cancelled_by_store', 'refunded');
$$;

create or replace function public.require_member(p_restaurant uuid, p_role public.member_role)
returns void
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  if not public.is_member(p_restaurant, p_role) and not public.is_platform_admin() then
    raise exception 'not allowed' using errcode = '42501';
  end if;
end;
$$;

create or replace function public.require_platform_admin()
returns void
language plpgsql
stable
set search_path = ''
as $$
begin
  if not public.is_platform_admin() then
    raise exception 'platform admins only' using errcode = '42501';
  end if;
end;
$$;

-- The restaurant's reporting timezone: the location's, else its first one's.
create or replace function public.report_tz(p_restaurant uuid, p_location uuid)
returns text
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select timezone from public.locations where id = p_location),
    (select timezone from public.locations where restaurant_id = p_restaurant
      order by created_at limit 1),
    'America/New_York');
$$;

-- ================================================================ CRM

create table public.customer_notes (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  author_id uuid references auth.users (id) on delete set null default auth.uid(),
  note text not null check (char_length(note) between 1 and 2000),
  created_at timestamptz not null default now()
);
create index customer_notes_idx on public.customer_notes (restaurant_id, user_id, created_at desc);
alter table public.customer_notes enable row level security;

create policy customer_notes_select on public.customer_notes
  for select to authenticated using (public.is_member(restaurant_id, 'manager'));
create policy customer_notes_insert on public.customer_notes
  for insert to authenticated
  with check (public.is_member(restaurant_id, 'manager') and author_id = (select auth.uid()));
create policy customer_notes_delete on public.customer_notes
  for delete to authenticated
  using (public.is_member(restaurant_id, 'manager')
         and (author_id = (select auth.uid()) or public.is_member(restaurant_id, 'owner')));
grant select, insert, delete on public.customer_notes to authenticated;

-- Everyone who has placed a real order at the restaurant.
create or replace function public.restaurant_customers(
  p_restaurant uuid,
  p_search text default null,
  p_limit int default 50,
  p_offset int default 0
)
returns table (
  user_id uuid, name text, email text, phone text,
  orders_count int, lifetime_cents bigint, last_order_at timestamptz,
  tier text, points int, member boolean,
  marketing_email boolean, marketing_sms boolean
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_q text := nullif(trim(coalesce(p_search, '')), '');
begin
  perform public.require_member(p_restaurant, 'manager');
  return query
  with agg as (
    select o.user_id as uid,
           count(*)::int as n,
           sum(o.total_cents - o.refunded_cents)::bigint as spend,
           max(o.created_at) as last_at
    from public.orders o
    where o.restaurant_id = p_restaurant and o.user_id is not null
      and public.is_valid_order(o.status) and not public.is_cancelled_order(o.status)
    group by o.user_id
  )
  select a.uid, p.full_name, p.email, p.phone, a.n, a.spend, a.last_at,
         t.name, coalesce(public.loyalty_spendable(la.id), 0), la.id is not null,
         coalesce(p.marketing_email, false), coalesce(p.marketing_sms, false)
  from agg a
  left join public.profiles p on p.id = a.uid
  left join public.loyalty_programs lp on lp.restaurant_id = p_restaurant
  left join public.loyalty_accounts la on la.program_id = lp.id and la.user_id = a.uid
  left join public.loyalty_tiers t on t.id = la.tier_id
  where v_q is null
     or p.full_name ilike '%' || v_q || '%'
     or p.email ilike '%' || v_q || '%'
     or regexp_replace(coalesce(p.phone, ''), '\D', '', 'g')
        like '%' || nullif(regexp_replace(v_q, '\D', '', 'g'), '') || '%'
  order by a.last_at desc
  limit least(greatest(p_limit, 1), 10000) offset greatest(p_offset, 0);
end;
$$;

create or replace function public.restaurant_customer(p_restaurant uuid, p_user uuid)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_account uuid;
  v_out jsonb;
begin
  perform public.require_member(p_restaurant, 'manager');
  select la.id into v_account
  from public.loyalty_accounts la
  join public.loyalty_programs lp on lp.id = la.program_id
  where lp.restaurant_id = p_restaurant and la.user_id = p_user;

  select jsonb_build_object(
    'user_id', p_user,
    'name', p.full_name, 'email', p.email, 'phone', p.phone,
    'marketing_email', p.marketing_email, 'marketing_sms', p.marketing_sms,
    'customer_since', (select min(created_at) from public.orders
                       where restaurant_id = p_restaurant and user_id = p_user
                         and public.is_valid_order(status)),
    'account', case when v_account is null then null else (
      select jsonb_build_object(
        'id', la.id, 'available', public.loyalty_spendable(la.id),
        'tier', t.name, 'flagged_at', la.flagged_at, 'flag_reason', la.flag_reason)
      from public.loyalty_accounts la
      left join public.loyalty_tiers t on t.id = la.tier_id
      where la.id = v_account) end,
    'orders', coalesce((
      select jsonb_agg(x order by x.created_at desc) from (
        select o.id, o.short_code, o.created_at, o.status, o.mode,
               o.total_cents, o.refunded_cents, o.points_earned
        from public.orders o
        where o.restaurant_id = p_restaurant and o.user_id = p_user
          and public.is_valid_order(o.status)
        order by o.created_at desc limit 50) x), '[]'::jsonb),
    'ledger', coalesce((
      select jsonb_agg(x order by x.created_at desc) from (
        select l.id, l.type, l.points, l.status, l.reason, l.order_id, l.expires_at, l.created_at
        from public.loyalty_ledger l
        where l.account_id = v_account
        order by l.created_at desc limit 50) x), '[]'::jsonb),
    'notes', coalesce((
      select jsonb_agg(x order by x.created_at desc) from (
        select n.id, n.note, n.created_at, a.full_name as author
        from public.customer_notes n
        left join public.profiles a on a.id = n.author_id
        where n.restaurant_id = p_restaurant and n.user_id = p_user
        order by n.created_at desc limit 100) x), '[]'::jsonb),
    'tickets', coalesce((
      select jsonb_agg(x order by x.created_at desc) from (
        select s.id, s.type, s.message, s.status, s.reply, s.created_at
        from public.support_tickets s
        where s.restaurant_id = p_restaurant and s.user_id = p_user
        order by s.created_at desc limit 50) x), '[]'::jsonb)
  ) into v_out
  from public.profiles p where p.id = p_user;
  return v_out;
end;
$$;

-- ================================================================ reviews

create or replace function public.restaurant_reviews(
  p_restaurant uuid,
  p_location uuid default null,
  p_stars int[] default null,
  p_only_comments boolean default false,
  p_limit int default 50,
  p_offset int default 0
)
returns table (
  id uuid, order_id uuid, short_code text, first_name text, location_name text,
  mode public.fulfillment_mode, food_stars smallint, delivery_thumb boolean,
  comment text, photo_path text, created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public.require_member(p_restaurant, 'staff');
  return query
  select r.id, r.order_id, o.short_code,
         split_part(coalesce(p.full_name, 'Guest'), ' ', 1),
         l.name, o.mode, r.food_stars, r.delivery_thumb, r.comment, r.photo_path,
         r.created_at
  from public.ratings r
  join public.orders o on o.id = r.order_id
  join public.locations l on l.id = r.location_id
  left join public.profiles p on p.id = r.user_id
  where o.restaurant_id = p_restaurant
    and (p_location is null or r.location_id = p_location)
    and (p_stars is null or r.food_stars = any (p_stars))
    and (not p_only_comments or nullif(trim(r.comment), '') is not null)
  order by r.created_at desc
  limit least(greatest(p_limit, 1), 200) offset greatest(p_offset, 0);
end;
$$;

create or replace function public.review_summary(
  p_restaurant uuid,
  p_location uuid default null,
  p_days int default 90
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare v_out jsonb;
begin
  perform public.require_member(p_restaurant, 'staff');
  select jsonb_build_object(
    'count', count(*),
    'average', round(avg(r.food_stars)::numeric, 2),
    'by_star', jsonb_build_object(
      '5', count(*) filter (where r.food_stars = 5),
      '4', count(*) filter (where r.food_stars = 4),
      '3', count(*) filter (where r.food_stars = 3),
      '2', count(*) filter (where r.food_stars = 2),
      '1', count(*) filter (where r.food_stars = 1)),
    'thumbs_up', count(*) filter (where r.delivery_thumb),
    'thumbs_total', count(r.delivery_thumb),
    'with_comment', count(*) filter (where nullif(trim(r.comment), '') is not null))
  into v_out
  from public.ratings r
  join public.locations l on l.id = r.location_id
  where l.restaurant_id = p_restaurant
    and (p_location is null or r.location_id = p_location)
    and r.created_at >= now() - make_interval(days => greatest(p_days, 1));
  return v_out;
end;
$$;

-- ================================================================ support

alter table public.support_tickets
  add column if not exists restaurant_id uuid references public.restaurants (id) on delete cascade,
  add column if not exists reply text check (char_length(reply) <= 2000),
  add column if not exists replied_at timestamptz,
  add column if not exists resolved_by uuid references auth.users (id) on delete set null,
  add column if not exists resolved_at timestamptz,
  add column if not exists refund_cents int not null default 0 check (refund_cents >= 0),
  add column if not exists points_given int not null default 0 check (points_given >= 0),
  add column if not exists escalated_at timestamptz,
  add column if not exists escalation_note text check (char_length(escalation_note) <= 1000);

update public.support_tickets s set restaurant_id = o.restaurant_id
from public.orders o where o.id = s.order_id and s.restaurant_id is null;
create index if not exists support_tickets_restaurant_idx
  on public.support_tickets (restaurant_id, status, created_at desc);
create index if not exists support_tickets_escalated_idx
  on public.support_tickets (escalated_at) where escalated_at is not null;

-- restaurant_id always follows the order; customers can't point it elsewhere.
create or replace function public.support_ticket_restaurant()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
begin
  if new.order_id is not null then
    select restaurant_id into new.restaurant_id from public.orders where id = new.order_id;
  elsif tg_op = 'INSERT' then
    new.restaurant_id := null;
  end if;
  return new;
end;
$$;
create trigger support_ticket_restaurant
  before insert or update of order_id on public.support_tickets
  for each row execute function public.support_ticket_restaurant();

-- Merchants change tickets only through resolve_ticket / escalate_ticket.
drop policy if exists support_tickets_update_merchant on public.support_tickets;
revoke update on public.support_tickets from authenticated;
-- Customers insert only these columns.
revoke insert on public.support_tickets from authenticated;
grant insert (id, order_id, user_id, type, message) on public.support_tickets to authenticated;

create or replace function public.restaurant_tickets(
  p_restaurant uuid,
  p_status public.ticket_status default null,
  p_limit int default 100
)
returns table (
  id uuid, order_id uuid, short_code text, user_id uuid, customer_name text,
  type text, message text, status public.ticket_status, reply text,
  refund_cents int, points_given int, created_at timestamptz,
  order_total_cents int, order_refunded_cents int, payment_status public.payment_status,
  loyalty_account_id uuid, escalated_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public.require_member(p_restaurant, 'manager');
  return query
  select s.id, s.order_id, o.short_code, s.user_id, p.full_name, s.type, s.message,
         s.status, s.reply, s.refund_cents, s.points_given, s.created_at,
         o.total_cents, o.refunded_cents, o.payment_status, la.id, s.escalated_at
  from public.support_tickets s
  left join public.orders o on o.id = s.order_id
  left join public.profiles p on p.id = s.user_id
  left join public.loyalty_programs lp on lp.restaurant_id = s.restaurant_id
  left join public.loyalty_accounts la on la.program_id = lp.id and la.user_id = s.user_id
  where s.restaurant_id = p_restaurant
    and (p_status is null or s.status = p_status)
  order by (s.status = 'open') desc, s.created_at desc
  limit least(greatest(p_limit, 1), 500);
end;
$$;

-- Reply, give points and close. Refunds go through merchant_order_action
-- first (Stripe); the ticket records what was actually refunded since it
-- was opened, from the refunds table rather than the client.
create or replace function public.resolve_ticket(
  p_ticket uuid,
  p_reply text,
  p_points int default 0,
  p_status public.ticket_status default 'resolved'
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  t public.support_tickets;
  v_account uuid;
  v_refund int := 0;
  v_name text;
begin
  select * into t from public.support_tickets where id = p_ticket for update;
  if t.id is null or t.restaurant_id is null then
    raise exception 'ticket not found' using errcode = 'P0002';
  end if;
  perform public.require_member(t.restaurant_id, 'manager');
  if p_status = 'open' then
    raise exception 'Choose resolved or closed.' using errcode = '22023';
  end if;
  if nullif(trim(coalesce(p_reply, '')), '') is null then
    raise exception 'Write a reply so the guest knows what happened.' using errcode = '22023';
  end if;
  if coalesce(p_points, 0) < 0 or coalesce(p_points, 0) > 10000 then
    raise exception 'Give between 0 and 10,000 points.' using errcode = '22023';
  end if;

  if coalesce(p_points, 0) > 0 then
    select la.id into v_account
    from public.loyalty_accounts la
    join public.loyalty_programs lp on lp.id = la.program_id
    where lp.restaurant_id = t.restaurant_id and la.user_id = t.user_id;
    if v_account is null then
      raise exception 'This guest isn''t in your rewards program.' using errcode = '22023';
    end if;
    perform public.loyalty_adjust(v_account, p_points, 'Sorry about order issue: ' || t.type);
  end if;

  if t.order_id is not null then
    select coalesce(sum(amount_cents), 0) into v_refund
    from public.refunds where order_id = t.order_id and created_at >= t.created_at;
  end if;

  update public.support_tickets
     set status = p_status, reply = trim(p_reply), replied_at = now(),
         resolved_by = (select auth.uid()), resolved_at = now(),
         refund_cents = v_refund, points_given = points_given + coalesce(p_points, 0),
         updated_at = now()
   where id = t.id;

  select name into v_name from public.restaurants where id = t.restaurant_id;
  insert into public.notifications_outbox (user_id, channel, template, payload)
  select t.user_id, ch, 'support_reply', jsonb_build_object(
           'restaurant_name', v_name, 'reply', trim(p_reply),
           'refund_cents', v_refund, 'points', coalesce(p_points, 0),
           'short_code', (select short_code from public.orders where id = t.order_id))
  from unnest(array['push', 'email']::public.notification_channel[]) ch;

  insert into public.audit_log (restaurant_id, actor_user_id, action, entity, entity_id, before, after)
  values (t.restaurant_id, (select auth.uid()), 'ticket.resolve', 'support_ticket', t.id,
          jsonb_build_object('status', t.status),
          jsonb_build_object('status', p_status, 'points', coalesce(p_points, 0),
                             'refund_cents', v_refund));
end;
$$;

create or replace function public.escalate_ticket(p_ticket uuid, p_note text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare t public.support_tickets;
begin
  select * into t from public.support_tickets where id = p_ticket;
  if t.id is null or t.restaurant_id is null then
    raise exception 'ticket not found' using errcode = 'P0002';
  end if;
  perform public.require_member(t.restaurant_id, 'manager');
  update public.support_tickets
     set escalated_at = now(), escalation_note = nullif(trim(p_note), ''), updated_at = now()
   where id = t.id;
  insert into public.audit_log (restaurant_id, actor_user_id, action, entity, entity_id, after)
  values (t.restaurant_id, (select auth.uid()), 'ticket.escalate', 'support_ticket', t.id,
          jsonb_build_object('note', p_note));
end;
$$;

-- ================================================================ reports

create or replace function public.report_period(
  p_restaurant uuid,
  p_location uuid,
  p_from timestamptz,
  p_to timestamptz
)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  with o as (
    select * from public.orders
    where restaurant_id = p_restaurant
      and (p_location is null or location_id = p_location)
      and created_at >= p_from and created_at < p_to
      and public.is_valid_order(status)
  ), good as (
    select * from o where not public.is_cancelled_order(status)
  ), firsts as (
    select user_id, min(created_at) as first_at
    from public.orders
    where restaurant_id = p_restaurant and user_id is not null
      and public.is_valid_order(status) and not public.is_cancelled_order(status)
    group by user_id
  ), buyers as (
    select distinct g.user_id, f.first_at >= p_from as is_new
    from good g join firsts f using (user_id)
  )
  select jsonb_build_object(
    'sales_cents', coalesce((select sum(subtotal_cents - discount_cents) from good), 0),
    'gross_cents', coalesce((select sum(total_cents) from good), 0),
    'refunded_cents', coalesce((select sum(refunded_cents) from o), 0),
    'tips_cents', coalesce((select sum(tip_cents) from good), 0),
    'tax_cents', coalesce((select sum(tax_cents) from good), 0),
    'orders', (select count(*) from good),
    'aov_cents', coalesce((select round(avg(subtotal_cents - discount_cents)) from good), 0),
    'avg_prep_minutes', (select round(avg(extract(epoch from ready_at - accepted_at) / 60)::numeric, 1)
                         from good where ready_at is not null and accepted_at is not null
                           and ready_at > accepted_at),
    'cancelled', (select count(*) from o where public.is_cancelled_order(status)),
    'placed', (select count(*) from o),
    'new_customers', (select count(*) from buyers where is_new),
    'returning_customers', (select count(*) from buyers where not is_new),
    'loyalty_orders', (select count(*) from good where loyalty_account_id is not null),
    'promo_cost_cents', coalesce((select sum(discount_cents) from good
                                  where promotion_id is not null), 0),
    'reward_cost_cents', coalesce((select sum(discount_cents) from good
                                   where reward_redemption_id is not null
                                     and promotion_id is null), 0),
    'modes', jsonb_build_object(
      'delivery', (select count(*) from good where mode = 'delivery'),
      'pickup', (select count(*) from good where mode = 'pickup'),
      'curbside', (select count(*) from good where mode = 'curbside'))
  );
$$;

-- Dashboard (DESIGN §9.3). p_from / p_to are local dates, inclusive.
create or replace function public.report_dashboard(
  p_restaurant uuid,
  p_location uuid,
  p_from date,
  p_to date
)
returns jsonb
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  v_tz text;
  v_from timestamptz;
  v_to timestamptz;
  v_len interval;
  v_out jsonb;
begin
  perform public.require_member(p_restaurant, 'manager');
  if p_location is not null and not public.can_access_location(p_location, 'manager')
     and not public.is_platform_admin() then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_to < p_from or p_to - p_from > 366 then
    raise exception 'Pick a range of up to a year.' using errcode = '22023';
  end if;
  v_tz := public.report_tz(p_restaurant, p_location);
  v_from := p_from::timestamp at time zone v_tz;
  v_to := (p_to + 1)::timestamp at time zone v_tz;
  v_len := v_to - v_from;

  with good as (
    select * from public.orders
    where restaurant_id = p_restaurant
      and (p_location is null or location_id = p_location)
      and created_at >= v_from and created_at < v_to
      and public.is_valid_order(status) and not public.is_cancelled_order(status)
  )
  select jsonb_build_object(
    'timezone', v_tz,
    'current', public.report_period(p_restaurant, p_location, v_from, v_to),
    'previous', public.report_period(p_restaurant, p_location, v_from - v_len, v_from),
    'by_hour', (
      select jsonb_agg(jsonb_build_object('hour', h, 'orders', coalesce(x.n, 0),
                                          'sales_cents', coalesce(x.sales, 0)) order by h)
      from generate_series(0, 23) h
      left join (
        select extract(hour from created_at at time zone v_tz)::int as hr,
               count(*) as n, sum(subtotal_cents - discount_cents) as sales
        from good group by 1) x on x.hr = h),
    'by_day', coalesce((
      select jsonb_agg(jsonb_build_object('day', d::date, 'orders', coalesce(x.n, 0),
                                          'sales_cents', coalesce(x.sales, 0),
                                          'loyalty_orders', coalesce(x.loyal, 0)) order by d)
      from generate_series(p_from, p_to, interval '1 day') d
      left join (
        select (created_at at time zone v_tz)::date as dy, count(*) as n,
               sum(subtotal_cents - discount_cents) as sales,
               count(*) filter (where loyalty_account_id is not null) as loyal
        from good group by 1) x on x.dy = d::date), '[]'::jsonb),
    'top_items', coalesce((
      select jsonb_agg(t order by t.revenue_cents desc) from (
        select oi.name_snapshot as name, sum(oi.quantity)::int as quantity,
               sum(oi.line_total_cents)::bigint as revenue_cents
        from public.order_items oi join good g on g.id = oi.order_id
        group by oi.name_snapshot
        order by 3 desc limit 10) t), '[]'::jsonb),
    'loyalty', public.loyalty_liability(p_restaurant)
  ) into v_out;
  return v_out;
end;
$$;

-- Order rows for CSV export (same filters as the dashboard).
create or replace function public.report_orders(
  p_restaurant uuid,
  p_location uuid,
  p_from date,
  p_to date
)
returns table (
  short_code text, placed_at timestamptz, location_name text, mode public.fulfillment_mode,
  status public.order_status, subtotal_cents int, discount_cents int, delivery_fee_cents int,
  service_fee_cents int, other_fees_cents int, tax_cents int, tip_cents int,
  total_cents int, refunded_cents int, loyalty_member boolean, promo_code text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare v_tz text;
begin
  perform public.require_member(p_restaurant, 'manager');
  v_tz := public.report_tz(p_restaurant, p_location);
  return query
  select o.short_code, o.created_at, l.name, o.mode, o.status, o.subtotal_cents,
         o.discount_cents, o.delivery_fee_cents, o.service_fee_cents, o.other_fees_cents,
         o.tax_cents, o.tip_cents, o.total_cents, o.refunded_cents,
         o.loyalty_account_id is not null, pr.code::text
  from public.orders o
  join public.locations l on l.id = o.location_id
  left join public.promotions pr on pr.id = o.promotion_id
  where o.restaurant_id = p_restaurant
    and (p_location is null or o.location_id = p_location)
    and o.created_at >= p_from::timestamp at time zone v_tz
    and o.created_at < (p_to + 1)::timestamp at time zone v_tz
    and public.is_valid_order(o.status)
  order by o.created_at
  limit 50000;
end;
$$;

-- ================================================================ staff

create table public.staff_invites (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  email text not null check (email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$'),
  role public.member_role not null default 'staff',
  location_ids uuid[],
  invited_by uuid references auth.users (id) on delete set null,
  accepted_at timestamptz,
  accepted_by uuid references auth.users (id) on delete set null,
  expires_at timestamptz not null default now() + interval '14 days',
  created_at timestamptz not null default now()
);
create unique index staff_invites_pending_idx
  on public.staff_invites (restaurant_id, lower(email)) where accepted_at is null;
alter table public.staff_invites enable row level security;
create policy staff_invites_select on public.staff_invites
  for select to authenticated using (public.is_member(restaurant_id, 'manager'));
create policy staff_invites_delete on public.staff_invites
  for delete to authenticated
  using (accepted_at is null
         and (public.is_member(restaurant_id, 'owner')
              or (role = 'staff' and public.is_member(restaurant_id, 'manager'))));
grant select, delete on public.staff_invites to authenticated;

create or replace function public.invite_staff(
  p_restaurant uuid,
  p_email text,
  p_role public.member_role,
  p_location_ids uuid[] default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_email text := lower(trim(p_email));
  v_id uuid;
  v_name text;
begin
  if not public.is_member(p_restaurant, 'owner')
     and not (p_role = 'staff' and public.is_member(p_restaurant, 'manager')) then
    raise exception 'Only owners can invite managers and owners.' using errcode = '42501';
  end if;
  if v_email !~* '^[^@\s]+@[^@\s]+\.[^@\s]+$' then
    raise exception 'Enter a valid email, like name@example.com.' using errcode = '22023';
  end if;
  if p_location_ids is not null and exists (
    select 1 from unnest(p_location_ids) lid
    where not exists (select 1 from public.locations
                      where id = lid and restaurant_id = p_restaurant)) then
    raise exception 'Pick locations from this restaurant.' using errcode = '22023';
  end if;
  if exists (
    select 1 from public.restaurant_members m join auth.users u on u.id = m.user_id
    where m.restaurant_id = p_restaurant and lower(u.email) = v_email and m.active) then
    raise exception 'They''re already on your team.' using errcode = '23505';
  end if;

  delete from public.staff_invites
   where restaurant_id = p_restaurant and lower(email) = v_email and accepted_at is null;
  insert into public.staff_invites (restaurant_id, email, role, location_ids, invited_by)
  values (p_restaurant, v_email, p_role, p_location_ids, (select auth.uid()))
  returning id into v_id;

  select name into v_name from public.restaurants where id = p_restaurant;
  insert into public.notifications_outbox (user_id, channel, template, payload)
  values (null, 'email', 'staff_invite', jsonb_build_object(
    'to', v_email, 'restaurant_name', v_name, 'role', p_role,
    'inviter', (select full_name from public.profiles where id = (select auth.uid()))));

  insert into public.audit_log (restaurant_id, actor_user_id, action, entity, entity_id, after)
  values (p_restaurant, (select auth.uid()), 'staff.invite', 'staff_invite', v_id,
          jsonb_build_object('email', v_email, 'role', p_role, 'location_ids', p_location_ids));
  return v_id;
end;
$$;

-- Called after sign-in: joins every pending invite for the user's verified email.
create or replace function public.accept_staff_invites()
returns int
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_email text;
  inv public.staff_invites;
  n int := 0;
begin
  select lower(email) into v_email from auth.users
  where id = v_uid and email_confirmed_at is not null;
  if v_email is null then return 0; end if;
  for inv in
    select * from public.staff_invites
    where lower(email) = v_email and accepted_at is null and expires_at > now()
    for update
  loop
    insert into public.restaurant_members (restaurant_id, user_id, role, location_ids, active)
    values (inv.restaurant_id, v_uid, inv.role, inv.location_ids, true)
    on conflict (restaurant_id, user_id) do update
      set role = excluded.role, location_ids = excluded.location_ids, active = true,
          updated_at = now();
    update public.staff_invites set accepted_at = now(), accepted_by = v_uid where id = inv.id;
    insert into public.audit_log (restaurant_id, actor_user_id, action, entity, entity_id, after)
    values (inv.restaurant_id, v_uid, 'staff.join', 'restaurant_member', inv.id,
            jsonb_build_object('role', inv.role));
    n := n + 1;
  end loop;
  return n;
end;
$$;

create or replace function public.list_staff(p_restaurant uuid)
returns table (
  member_id uuid, user_id uuid, name text, email text, role public.member_role,
  location_ids uuid[], active boolean, has_pin boolean, joined_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public.require_member(p_restaurant, 'manager');
  return query
  select m.id, m.user_id, p.full_name, coalesce(p.email, u.email::text), m.role,
         m.location_ids, m.active, m.pin_hash is not null, m.created_at
  from public.restaurant_members m
  left join public.profiles p on p.id = m.user_id
  left join auth.users u on u.id = m.user_id
  where m.restaurant_id = p_restaurant
  order by m.active desc, public.role_rank(m.role) desc, p.full_name;
end;
$$;

-- Owners change role, locations and active. Nobody locks the restaurant out.
create or replace function public.update_member(
  p_member uuid,
  p_role public.member_role,
  p_location_ids uuid[],
  p_active boolean
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare m public.restaurant_members;
begin
  select * into m from public.restaurant_members where id = p_member for update;
  if m.id is null then raise exception 'member not found' using errcode = 'P0002'; end if;
  if not public.is_member(m.restaurant_id, 'owner') then
    raise exception 'Only owners can change the team.' using errcode = '42501';
  end if;
  if m.user_id = (select auth.uid()) and (p_role <> m.role or not p_active) then
    raise exception 'You can''t change your own role. Ask another owner.' using errcode = '22023';
  end if;
  if m.role = 'owner' and (p_role <> 'owner' or not p_active) and (
    select count(*) from public.restaurant_members
    where restaurant_id = m.restaurant_id and role = 'owner' and active) <= 1 then
    raise exception 'Every restaurant needs at least one owner.' using errcode = '22023';
  end if;
  if p_location_ids is not null and exists (
    select 1 from unnest(p_location_ids) lid
    where not exists (select 1 from public.locations
                      where id = lid and restaurant_id = m.restaurant_id)) then
    raise exception 'Pick locations from this restaurant.' using errcode = '22023';
  end if;
  update public.restaurant_members
     set role = p_role, location_ids = p_location_ids, active = p_active, updated_at = now()
   where id = m.id;
  insert into public.audit_log (restaurant_id, actor_user_id, action, entity, entity_id, before, after)
  values (m.restaurant_id, (select auth.uid()), 'staff.update', 'restaurant_member', m.id,
          jsonb_build_object('role', m.role, 'location_ids', m.location_ids, 'active', m.active),
          jsonb_build_object('role', p_role, 'location_ids', p_location_ids, 'active', p_active));
end;
$$;

-- Managers set PINs for staff; owners for anyone.
create or replace function public.set_member_pin(p_member uuid, p_pin text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare m public.restaurant_members;
begin
  select * into m from public.restaurant_members where id = p_member;
  if m.id is null then raise exception 'member not found' using errcode = 'P0002'; end if;
  if not public.is_member(m.restaurant_id, 'owner')
     and not (m.role = 'staff' and public.is_member(m.restaurant_id, 'manager')) then
    raise exception 'Ask an owner to set this PIN.' using errcode = '42501';
  end if;
  if p_pin !~ '^\d{4}$' then
    raise exception 'Use a 4-digit PIN.' using errcode = '22023';
  end if;
  update public.restaurant_members
     set pin_hash = extensions.crypt(p_pin, extensions.gen_salt('bf')), updated_at = now()
   where id = m.id;
  insert into public.audit_log (restaurant_id, actor_user_id, action, entity, entity_id)
  values (m.restaurant_id, (select auth.uid()), 'staff.pin', 'restaurant_member', m.id);
end;
$$;

-- ---------------------------------------------------------------- audit

-- Price changes are sensitive (PRD §5.11).
create or replace function public.audit_price_change()
returns trigger
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_restaurant uuid;
  v_old int;
  v_new int;
  v_name text;
  v_entity uuid;
begin
  if tg_table_name = 'items' then
    v_entity := new.id;
    v_restaurant := new.restaurant_id; v_old := old.base_price_cents;
    v_new := new.base_price_cents; v_name := new.name;
  elsif tg_table_name = 'modifiers' then
    v_entity := new.id;
    select g.restaurant_id into v_restaurant from public.modifier_groups g where g.id = new.group_id;
    v_old := old.price_cents; v_new := new.price_cents; v_name := new.name;
  else
    v_entity := new.item_id;
    select i.restaurant_id, i.name into v_restaurant, v_name
    from public.items i where i.id = new.item_id;
    v_old := old.price_cents; v_new := new.price_cents;
  end if;
  if v_old is distinct from v_new then
    insert into public.audit_log (restaurant_id, actor_user_id, action, entity, entity_id, before, after)
    values (v_restaurant, (select auth.uid()), 'price.change', tg_table_name, v_entity,
            jsonb_build_object('price_cents', v_old, 'name', v_name),
            jsonb_build_object('price_cents', v_new, 'name', v_name));
  end if;
  return new;
end;
$$;
create trigger audit_item_price after update of base_price_cents on public.items
  for each row execute function public.audit_price_change();
create trigger audit_modifier_price after update of price_cents on public.modifiers
  for each row execute function public.audit_price_change();
create trigger audit_override_price after update of price_cents on public.item_location_overrides
  for each row execute function public.audit_price_change();

create or replace function public.audit_feed(
  p_restaurant uuid,
  p_before timestamptz default null,
  p_limit int default 50,
  p_prefix text default null
)
returns table (
  id uuid, action text, entity text, entity_id uuid, actor_name text,
  before jsonb, after jsonb, created_at timestamptz
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public.require_member(p_restaurant, 'manager');
  return query
  select a.id, a.action, a.entity, a.entity_id,
         coalesce(p.full_name, case when a.actor_user_id is null then 'System' else 'Someone' end),
         a.before, a.after, a.created_at
  from public.audit_log a
  left join public.profiles p on p.id = a.actor_user_id
  where a.restaurant_id = p_restaurant
    and (p_before is null or a.created_at < p_before)
    and (p_prefix is null or a.action like p_prefix || '%')
  order by a.created_at desc
  limit least(greatest(p_limit, 1), 200);
end;
$$;

-- ================================================================ admin

create table public.feature_flags (
  key text primary key check (key ~ '^[a-z0-9_]+$'),
  enabled boolean not null default false,
  description text,
  payload jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);
alter table public.feature_flags enable row level security;
create policy feature_flags_read on public.feature_flags
  for select to anon, authenticated using (true);
create policy feature_flags_admin_insert on public.feature_flags
  for insert to authenticated with check (public.is_platform_admin());
create policy feature_flags_admin_update on public.feature_flags
  for update to authenticated
  using (public.is_platform_admin()) with check (public.is_platform_admin());
create policy feature_flags_admin_delete on public.feature_flags
  for delete to authenticated using (public.is_platform_admin());
grant select on public.feature_flags to anon, authenticated;
grant insert, update, delete on public.feature_flags to authenticated;

insert into public.feature_flags (key, enabled, description, payload) values
  ('min_app_version', true, 'Force update below these builds', '{"ios": 1, "android": 1}'),
  ('scheduled_orders', true, 'Customers can schedule orders', '{}'),
  ('referrals', true, 'Referral codes in the Rewards tab', '{}'),
  ('review_replies', false, 'Merchants reply to reviews publicly (v1.1)', '{}')
on conflict (key) do nothing;

create or replace function public.admin_restaurants(
  p_status public.restaurant_status default null,
  p_search text default null
)
returns table (
  id uuid, name text, slug text, status public.restaurant_status, commission_bps int,
  created_at timestamptz, locations int, owner_email text, stripe_connected boolean,
  toast_locations int, orders_30d int, gmv_30d_cents bigint
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public.require_platform_admin();
  return query
  select r.id, r.name, r.slug, r.status, r.commission_bps, r.created_at,
         (select count(*)::int from public.locations l where l.restaurant_id = r.id),
         (select u.email::text from public.restaurant_members m join auth.users u on u.id = m.user_id
          where m.restaurant_id = r.id and m.role = 'owner' and m.active
          order by m.created_at limit 1),
         r.stripe_account_id is not null,
         (select count(*)::int from public.toast_location_links t
          join public.locations l on l.id = t.location_id where l.restaurant_id = r.id),
         (select count(*)::int from public.orders o where o.restaurant_id = r.id
            and o.created_at > now() - interval '30 days'
            and public.is_valid_order(o.status) and not public.is_cancelled_order(o.status)),
         (select coalesce(sum(o.total_cents - o.refunded_cents), 0)::bigint
          from public.orders o where o.restaurant_id = r.id
            and o.created_at > now() - interval '30 days' and public.is_valid_order(o.status))
  from public.restaurants r
  where (p_status is null or r.status = p_status)
    and (nullif(trim(coalesce(p_search, '')), '') is null
         or r.name ilike '%' || trim(p_search) || '%' or r.slug ilike '%' || trim(p_search) || '%')
  order by (r.status = 'pending') desc, r.created_at desc
  limit 500;
end;
$$;

create or replace function public.admin_set_commission(p_restaurant uuid, p_bps int)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare v_old int;
begin
  perform public.require_platform_admin();
  if p_bps < 0 or p_bps > 3000 then
    raise exception 'Commission should be between 0%% and 30%%.' using errcode = '22023';
  end if;
  select commission_bps into v_old from public.restaurants where id = p_restaurant for update;
  if v_old is null then raise exception 'restaurant not found' using errcode = 'P0002'; end if;
  update public.restaurants set commission_bps = p_bps, updated_at = now() where id = p_restaurant;
  insert into public.audit_log (restaurant_id, actor_user_id, action, entity, entity_id, before, after)
  values (p_restaurant, (select auth.uid()), 'admin.commission', 'restaurant', p_restaurant,
          jsonb_build_object('commission_bps', v_old), jsonb_build_object('commission_bps', p_bps));
end;
$$;

create or replace function public.admin_orders(
  p_search text default null,
  p_status public.order_status default null,
  p_limit int default 100,
  p_offset int default 0
)
returns table (
  id uuid, short_code text, restaurant_id uuid, restaurant_name text,
  status public.order_status, payment_status public.payment_status, mode public.fulfillment_mode,
  total_cents int, refunded_cents int, customer_name text, created_at timestamptz,
  pos_sync_status text
)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare v_q text := nullif(trim(coalesce(p_search, '')), '');
begin
  perform public.require_platform_admin();
  return query
  select o.id, o.short_code, o.restaurant_id, r.name, o.status, o.payment_status, o.mode,
         o.total_cents, o.refunded_cents, coalesce(p.full_name, o.customer_snapshot ->> 'name'),
         o.created_at, o.pos_sync_status
  from public.orders o
  join public.restaurants r on r.id = o.restaurant_id
  left join public.profiles p on p.id = o.user_id
  where (p_status is null or o.status = p_status)
    and (v_q is null or o.short_code ilike v_q || '%' or r.name ilike '%' || v_q || '%'
         or p.full_name ilike '%' || v_q || '%' or p.email ilike '%' || v_q || '%'
         or o.id::text = v_q)
  order by o.created_at desc
  limit least(greatest(p_limit, 1), 500) offset greatest(p_offset, 0);
end;
$$;

create or replace function public.admin_tickets(p_open_only boolean default true)
returns table (
  id uuid, restaurant_id uuid, restaurant_name text, order_id uuid, short_code text,
  customer_name text, type text, message text, status public.ticket_status, reply text,
  escalation_note text, escalated_at timestamptz, created_at timestamptz,
  order_total_cents int, order_refunded_cents int
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public.require_platform_admin();
  return query
  select s.id, s.restaurant_id, r.name, s.order_id, o.short_code, p.full_name, s.type,
         s.message, s.status, s.reply, s.escalation_note, s.escalated_at, s.created_at,
         o.total_cents, o.refunded_cents
  from public.support_tickets s
  left join public.restaurants r on r.id = s.restaurant_id
  left join public.orders o on o.id = s.order_id
  left join public.profiles p on p.id = s.user_id
  where s.escalated_at is not null and (not p_open_only or s.status = 'open')
  order by s.escalated_at desc
  limit 500;
end;
$$;

-- Toast health across every linked location (bulk view, TOAST_INTEGRATION.md).
create or replace function public.admin_toast_overview()
returns table (
  location_id uuid, restaurant_name text, location_name text, status text,
  menu_last_synced_at timestamptz, last_order_synced_at timestamptz,
  last_webhook_at timestamptz, last_error text, pending_jobs int, failed_jobs int,
  dead_jobs int, unsynced_orders int
)
language plpgsql
stable
security definer
set search_path = ''
as $$
begin
  perform public.require_platform_admin();
  return query
  select t.location_id, r.name, l.name, t.status, t.menu_last_synced_at,
         t.last_order_synced_at, t.last_webhook_at, t.last_error,
         (select count(*)::int from public.pos_sync_jobs j
          where j.location_id = t.location_id and j.status in ('pending', 'running')),
         (select count(*)::int from public.pos_sync_jobs j
          where j.location_id = t.location_id and j.status = 'failed'),
         (select count(*)::int from public.pos_sync_jobs j
          where j.location_id = t.location_id and j.status = 'dead'),
         (select count(*)::int from public.orders o
          where o.location_id = t.location_id and o.pos_sync_status in ('pending', 'failed')
            and o.created_at > now() - interval '7 days')
  from public.toast_location_links t
  join public.locations l on l.id = t.location_id
  join public.restaurants r on r.id = l.restaurant_id
  order by (select count(*) from public.pos_sync_jobs j
            where j.location_id = t.location_id and j.status = 'dead') desc,
           r.name, l.name;
end;
$$;

-- Platform admins can resolve escalated tickets of any restaurant
-- (resolve_ticket uses require_member, which lets admins through).

-- ================================================================ grants

revoke execute on function
  public.require_member(uuid, public.member_role),
  public.report_tz(uuid, uuid),
  public.report_period(uuid, uuid, timestamptz, timestamptz),
  public.support_ticket_restaurant(),
  public.audit_price_change()
from public, anon, authenticated;

revoke execute on function
  public.restaurant_customers(uuid, text, int, int),
  public.restaurant_customer(uuid, uuid),
  public.restaurant_reviews(uuid, uuid, int[], boolean, int, int),
  public.review_summary(uuid, uuid, int),
  public.restaurant_tickets(uuid, public.ticket_status, int),
  public.resolve_ticket(uuid, text, int, public.ticket_status),
  public.escalate_ticket(uuid, text),
  public.report_dashboard(uuid, uuid, date, date),
  public.report_orders(uuid, uuid, date, date),
  public.invite_staff(uuid, text, public.member_role, uuid[]),
  public.accept_staff_invites(),
  public.list_staff(uuid),
  public.update_member(uuid, public.member_role, uuid[], boolean),
  public.set_member_pin(uuid, text),
  public.audit_feed(uuid, timestamptz, int, text),
  public.admin_restaurants(public.restaurant_status, text),
  public.admin_set_commission(uuid, int),
  public.admin_orders(text, public.order_status, int, int),
  public.admin_tickets(boolean),
  public.admin_toast_overview()
from public, anon;

grant execute on function
  public.restaurant_customers(uuid, text, int, int),
  public.restaurant_customer(uuid, uuid),
  public.restaurant_reviews(uuid, uuid, int[], boolean, int, int),
  public.review_summary(uuid, uuid, int),
  public.restaurant_tickets(uuid, public.ticket_status, int),
  public.resolve_ticket(uuid, text, int, public.ticket_status),
  public.escalate_ticket(uuid, text),
  public.report_dashboard(uuid, uuid, date, date),
  public.report_orders(uuid, uuid, date, date),
  public.invite_staff(uuid, text, public.member_role, uuid[]),
  public.accept_staff_invites(),
  public.list_staff(uuid),
  public.update_member(uuid, public.member_role, uuid[], boolean),
  public.set_member_pin(uuid, text),
  public.audit_feed(uuid, timestamptz, int, text),
  public.admin_restaurants(public.restaurant_status, text),
  public.admin_set_commission(uuid, int),
  public.admin_orders(text, public.order_status, int, int),
  public.admin_tickets(boolean),
  public.admin_toast_overview(),
  public.is_valid_order(public.order_status),
  public.is_cancelled_order(public.order_status),
  public.require_platform_admin()
to authenticated;
