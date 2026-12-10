-- P2 · Promotions & loyalty. The ledger is append-only and written only by
-- Edge Functions / triggers (service role). Balance = sum of the ledger.

create table public.promotions (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  name text not null,
  code extensions.citext,
  type public.promotion_type not null,
  -- percent_off: basis points; amount_off: cents; free_item/bogo: unused.
  value int not null default 0 check (value >= 0),
  min_subtotal_cents int not null default 0 check (min_subtotal_cents >= 0),
  item_ids uuid[] not null default '{}',
  category_ids uuid[] not null default '{}',
  modes public.fulfillment_mode[] not null default '{delivery,pickup,curbside}',
  starts_at timestamptz,
  ends_at timestamptz,
  schedule jsonb, -- [{weekday, starts, ends}]
  usage_limit int check (usage_limit > 0),
  per_customer_limit int check (per_customer_limit > 0),
  first_order_only boolean not null default false,
  members_only boolean not null default false,
  auto_apply boolean not null default false,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (type <> 'percent_off' or value between 1 and 10000),
  check (ends_at is null or starts_at is null or ends_at > starts_at)
);
create unique index promotions_code_idx on public.promotions (restaurant_id, code)
  where code is not null;

create table public.promotion_redemptions (
  id uuid primary key default gen_random_uuid(),
  promotion_id uuid not null references public.promotions (id) on delete cascade,
  order_id uuid not null references public.orders (id) on delete cascade,
  user_id uuid references auth.users (id) on delete set null,
  discount_cents int not null check (discount_cents >= 0),
  created_at timestamptz not null default now(),
  unique (promotion_id, order_id)
);
create index promotion_redemptions_user_idx on public.promotion_redemptions (promotion_id, user_id);

create table public.loyalty_programs (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null unique references public.restaurants (id) on delete cascade,
  name text not null default 'Rewards',
  active boolean not null default true,
  points_per_dollar numeric(6, 2) not null default 10 check (points_per_dollar >= 0),
  min_order_to_earn_cents int not null default 0,
  expiry_policy public.expiry_policy not null default 'inactivity',
  expiry_months int not null default 12 check (expiry_months > 0),
  birthday_reward_id uuid,
  referral_points_referrer int not null default 0,
  referral_points_referee int not null default 0,
  referral_min_order_cents int not null default 0,
  max_rewards_per_order int not null default 1 check (max_rewards_per_order >= 1),
  stack_with_promos boolean not null default false,
  point_value_millicents int not null default 100, -- 1 point ≈ $0.001 for reporting
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.loyalty_tiers (
  id uuid primary key default gen_random_uuid(),
  program_id uuid not null references public.loyalty_programs (id) on delete cascade,
  name text not null,
  threshold_points int not null default 0 check (threshold_points >= 0),
  multiplier numeric(4, 2) not null default 1 check (multiplier >= 1),
  benefits jsonb not null default '[]'::jsonb,
  position int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index loyalty_tiers_program_idx on public.loyalty_tiers (program_id, position);

create table public.rewards (
  id uuid primary key default gen_random_uuid(),
  program_id uuid not null references public.loyalty_programs (id) on delete cascade,
  name text not null,
  description text,
  image_path text,
  points_cost int not null check (points_cost > 0),
  type public.reward_type not null,
  item_id uuid references public.items (id) on delete set null,
  value int not null default 0 check (value >= 0),
  min_subtotal_cents int not null default 0,
  tier_id uuid references public.loyalty_tiers (id) on delete set null,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (type <> 'free_item' or item_id is not null)
);
create index rewards_program_idx on public.rewards (program_id);

alter table public.loyalty_programs
  add constraint loyalty_programs_birthday_reward_fk
  foreign key (birthday_reward_id) references public.rewards (id) on delete set null;

create table public.loyalty_accounts (
  id uuid primary key default gen_random_uuid(),
  program_id uuid not null references public.loyalty_programs (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  tier_id uuid references public.loyalty_tiers (id) on delete set null,
  enrolled_at timestamptz not null default now(),
  last_activity_at timestamptz not null default now(),
  referral_code text not null unique default public.generate_short_code(8),
  referred_by uuid references public.loyalty_accounts (id) on delete set null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (program_id, user_id)
);
create index loyalty_accounts_user_idx on public.loyalty_accounts (user_id);

create table public.loyalty_ledger (
  id uuid primary key default gen_random_uuid(),
  account_id uuid not null references public.loyalty_accounts (id) on delete cascade,
  order_id uuid references public.orders (id) on delete set null,
  type public.ledger_type not null,
  points int not null, -- signed
  status public.ledger_status not null,
  expires_at timestamptz,
  reason text,
  created_by uuid references auth.users (id) on delete set null,
  created_at timestamptz not null default now(),
  check (type <> 'adjust' or reason is not null)
);
create index loyalty_ledger_account_idx on public.loyalty_ledger (account_id, created_at desc);
create index loyalty_ledger_order_idx on public.loyalty_ledger (order_id);

-- Append-only: no updates or deletes, even for the service role.
create or replace function public.ledger_append_only()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  raise exception 'loyalty_ledger is append-only' using errcode = '42501';
end;
$$;
create trigger loyalty_ledger_no_update before update or delete on public.loyalty_ledger
  for each row execute function public.ledger_append_only();

-- Balances. Entries carry signed points; a pending earn later gets a
-- matching earn_confirm (+ available) and an equal negative pending entry.
create view public.loyalty_balances
with (security_invoker = true)
as
select
  a.id as account_id,
  a.program_id,
  a.user_id,
  coalesce(sum(l.points) filter (where l.status = 'available'), 0)::int as available,
  coalesce(sum(l.points) filter (where l.status = 'pending'), 0)::int as pending,
  coalesce(-sum(l.points) filter (where l.status = 'reserved'), 0)::int as reserved,
  coalesce(sum(l.points) filter (
    where l.points > 0 and l.status = 'available'
      and l.created_at > now() - interval '12 months'
  ), 0)::int as earned_12m
from public.loyalty_accounts a
left join public.loyalty_ledger l on l.account_id = a.id
group by a.id;

create or replace function public.program_restaurant(pid uuid)
returns uuid language sql stable security definer set search_path = ''
as $$ select restaurant_id from public.loyalty_programs where id = pid; $$;

create or replace function public.account_program(aid uuid)
returns uuid language sql stable security definer set search_path = ''
as $$ select program_id from public.loyalty_accounts where id = aid; $$;

create or replace function public.owns_account(aid uuid)
returns boolean language sql stable security definer set search_path = ''
as $$
  select exists (select 1 from public.loyalty_accounts where id = aid and user_id = (select auth.uid()));
$$;

-- ---------------------------------------------------------------- RLS
alter table public.promotions enable row level security;
alter table public.promotion_redemptions enable row level security;
alter table public.loyalty_programs enable row level security;
alter table public.loyalty_tiers enable row level security;
alter table public.rewards enable row level security;
alter table public.loyalty_accounts enable row level security;
alter table public.loyalty_ledger enable row level security;

-- Promotions: the public sees active, auto-applied (code-less) offers of live
-- restaurants. Codes are validated server-side so they never leak.
create policy promotions_select on public.promotions
  for select to anon, authenticated
  using (
    (active and auto_apply and code is null and public.is_live_restaurant(restaurant_id)
     and (ends_at is null or ends_at > now()))
    or public.is_member(restaurant_id, 'manager')
  );
create policy promotions_write on public.promotions
  for all to authenticated
  using (public.is_member(restaurant_id, 'manager'))
  with check (public.is_member(restaurant_id, 'manager'));

create policy promotion_redemptions_select on public.promotion_redemptions
  for select to authenticated
  using (
    user_id = (select auth.uid())
    or public.is_member(
      (select p.restaurant_id from public.promotions p where p.id = promotion_id), 'manager'
    )
  );

do $$
declare
  spec text[];
  specs text[][] := array[
    array['loyalty_programs', 'restaurant_id', 'active'],
    array['loyalty_tiers', 'public.program_restaurant(program_id)', 'true'],
    array['rewards', 'public.program_restaurant(program_id)', 'active']
  ];
begin
  foreach spec slice 1 in array specs loop
    execute format($f$
      create policy %1$s_select on public.%1$s for select to anon, authenticated
        using ((%3$s and public.is_live_restaurant(%2$s)) or public.is_member(%2$s));
      create policy %1$s_write on public.%1$s for all to authenticated
        using (public.is_member(%2$s, 'manager'))
        with check (public.is_member(%2$s, 'manager'));
    $f$, spec[1], spec[2], spec[3]);
  end loop;
end;
$$;

-- Accounts & ledger: customers read their own; members read their program's.
-- No client writes: enrolment, earn, redeem and adjust go through functions.
create policy loyalty_accounts_select on public.loyalty_accounts
  for select to authenticated
  using (user_id = (select auth.uid())
         or public.is_member(public.program_restaurant(program_id)));

create policy loyalty_ledger_select on public.loyalty_ledger
  for select to authenticated
  using (public.owns_account(account_id)
         or public.is_member(public.program_restaurant(public.account_program(account_id))));

-- Customers join a restaurant's program from the app.
create or replace function public.enroll_in_loyalty(p_program_id uuid)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  aid uuid;
begin
  if uid is null then
    raise exception 'sign in required' using errcode = '42501';
  end if;
  if not exists (
    select 1 from public.loyalty_programs p
    where p.id = p_program_id and p.active and public.is_live_restaurant(p.restaurant_id)
  ) then
    raise exception 'program not available' using errcode = '22023';
  end if;
  insert into public.loyalty_accounts (program_id, user_id, tier_id)
  values (
    p_program_id, uid,
    (select t.id from public.loyalty_tiers t where t.program_id = p_program_id
      order by t.threshold_points, t.position limit 1)
  )
  on conflict (program_id, user_id) do update set last_activity_at = excluded.last_activity_at
  returning id into aid;
  return aid;
end;
$$;
revoke execute on function public.enroll_in_loyalty from public, anon;
grant execute on function public.enroll_in_loyalty to authenticated;

alter table public.orders
  add constraint orders_promotion_fk
  foreign key (promotion_id) references public.promotions (id) on delete set null;
