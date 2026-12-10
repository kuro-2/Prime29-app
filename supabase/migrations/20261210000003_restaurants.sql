-- P2 · Restaurants, locations, hours, zones, fees, members + access helpers.

create table public.restaurants (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  slug text not null unique check (slug ~ '^[a-z0-9-]+$'),
  cuisine text[] not null default '{}',
  price_level smallint check (price_level between 1 and 4),
  logo_url text,
  cover_url text,
  brand_color text check (brand_color ~ '^#[0-9A-Fa-f]{6}$'),
  description text,
  status public.restaurant_status not null default 'draft',
  -- Set by the Stripe onboarding function only (column grants below).
  stripe_account_id text,
  commission_bps int not null default 1000 check (commission_bps between 0 and 10000),
  show_price_disclaimer boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index restaurants_name_trgm on public.restaurants using gin (name extensions.gin_trgm_ops);

create table public.locations (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  name text not null,
  phone text,
  line1 text not null,
  line2 text,
  city text not null,
  state char(2) not null check (state ~ '^[A-Z]{2}$'),
  zip text not null check (zip ~ '^\d{5}(-\d{4})?$'),
  lat double precision not null,
  lng double precision not null,
  location extensions.geography(point, 4326),
  timezone text not null default 'America/New_York',
  is_open_override public.open_override not null default 'auto',
  paused_until timestamptz,
  busy_extra_minutes int not null default 0 check (busy_extra_minutes >= 0),
  default_prep_minutes int not null default 20 check (default_prep_minutes > 0),
  accepts_delivery boolean not null default true,
  accepts_pickup boolean not null default true,
  accepts_curbside boolean not null default false,
  scheduling_days_ahead int not null default 3 check (scheduling_days_ahead between 0 and 14),
  lead_time_minutes int not null default 30,
  max_orders_per_slot int,
  auto_accept boolean not null default false,
  auto_cancel_minutes int not null default 8 check (auto_cancel_minutes > 0),
  pay_at_store boolean not null default false,
  pickup_tipping boolean not null default true,
  rating_avg numeric(3, 2),
  rating_count int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index locations_restaurant_idx on public.locations (restaurant_id);
create index locations_geo_idx on public.locations using gist (location);
create trigger locations_point before insert or update of lat, lng on public.locations
  for each row execute function public.sync_point_from_lat_lng();

create table public.opening_hours (
  id uuid primary key default gen_random_uuid(),
  location_id uuid not null references public.locations (id) on delete cascade,
  weekday smallint not null check (weekday between 0 and 6), -- 0 = Sunday
  opens time not null,
  closes time not null, -- closes <= opens means past midnight
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index opening_hours_location_idx on public.opening_hours (location_id, weekday);

create table public.special_hours (
  id uuid primary key default gen_random_uuid(),
  location_id uuid not null references public.locations (id) on delete cascade,
  date date not null,
  opens time,
  closes time,
  closed boolean not null default false,
  note text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  check (closed or (opens is not null and closes is not null))
);
create index special_hours_location_idx on public.special_hours (location_id, date);

create table public.delivery_zones (
  id uuid primary key default gen_random_uuid(),
  location_id uuid not null references public.locations (id) on delete cascade,
  name text not null,
  area extensions.geography(polygon, 4326) not null,
  fee_cents int not null default 0 check (fee_cents >= 0),
  min_order_cents int not null default 0 check (min_order_cents >= 0),
  extra_minutes int not null default 0,
  provider public.delivery_provider not null default 'in_house',
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index delivery_zones_area_idx on public.delivery_zones using gist (area);
create index delivery_zones_location_idx on public.delivery_zones (location_id);

create table public.fees (
  id uuid primary key default gen_random_uuid(),
  location_id uuid not null references public.locations (id) on delete cascade,
  type public.fee_type not null,
  mode public.fee_mode not null default 'flat',
  pct_bps int check (pct_bps between 0 and 10000),
  flat_cents int check (flat_cents >= 0),
  cap_cents int check (cap_cents >= 0),
  -- small_order: applies below this subtotal.
  threshold_cents int check (threshold_cents >= 0),
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
create index fees_location_idx on public.fees (location_id);

create table public.restaurant_members (
  id uuid primary key default gen_random_uuid(),
  restaurant_id uuid not null references public.restaurants (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  role public.member_role not null default 'staff',
  location_ids uuid[], -- null = all locations
  pin_hash text,
  active boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  unique (restaurant_id, user_id)
);
create index restaurant_members_user_idx on public.restaurant_members (user_id);

-- ---------------------------------------------------------------- helpers
-- security definer so policies can call them without recursive RLS.

create or replace function public.role_rank(r public.member_role)
returns int
language sql
immutable
set search_path = ''
as $$
  select case r when 'staff' then 1 when 'manager' then 2 when 'owner' then 3 end;
$$;

create or replace function public.is_member(
  rid uuid,
  min_role public.member_role default 'staff'
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.restaurant_members m
    where m.restaurant_id = rid
      and m.user_id = (select auth.uid())
      and m.active
      and public.role_rank(m.role) >= public.role_rank(min_role)
  );
$$;

create or replace function public.can_access_location(
  lid uuid,
  min_role public.member_role default 'staff'
)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1
    from public.locations l
    join public.restaurant_members m on m.restaurant_id = l.restaurant_id
    where l.id = lid
      and m.user_id = (select auth.uid())
      and m.active
      and public.role_rank(m.role) >= public.role_rank(min_role)
      and (m.location_ids is null or lid = any (m.location_ids))
  );
$$;

create or replace function public.is_live_restaurant(rid uuid)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (select 1 from public.restaurants r where r.id = rid and r.status = 'live');
$$;

create or replace function public.location_restaurant(lid uuid)
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select restaurant_id from public.locations where id = lid;
$$;

-- ---------------------------------------------------------------- RLS
alter table public.restaurants enable row level security;
alter table public.locations enable row level security;
alter table public.opening_hours enable row level security;
alter table public.special_hours enable row level security;
alter table public.delivery_zones enable row level security;
alter table public.fees enable row level security;
alter table public.restaurant_members enable row level security;

-- restaurants: anyone reads live ones; members read their own in any status;
-- owners edit profile fields only (Stripe id & commission are server-set).
create policy restaurants_select on public.restaurants
  for select to anon, authenticated
  using (status = 'live' or public.is_member(id));
create policy restaurants_update_owner on public.restaurants
  for update to authenticated
  using (public.is_member(id, 'owner')) with check (public.is_member(id, 'owner'));
revoke update on public.restaurants from authenticated, anon;
grant update (name, cuisine, price_level, logo_url, cover_url, brand_color, description,
  show_price_disclaimer) on public.restaurants to authenticated;

create policy locations_select on public.locations
  for select to anon, authenticated
  using (public.is_live_restaurant(restaurant_id) or public.is_member(restaurant_id));
create policy locations_insert_owner on public.locations
  for insert to authenticated with check (public.is_member(restaurant_id, 'owner'));
create policy locations_update_manager on public.locations
  for update to authenticated
  using (public.can_access_location(id, 'manager'))
  with check (public.can_access_location(id, 'manager'));
create policy locations_delete_owner on public.locations
  for delete to authenticated using (public.is_member(restaurant_id, 'owner'));
-- Ratings are maintained by trigger, never by the merchant.
revoke update on public.locations from authenticated, anon;
grant update (name, phone, line1, line2, city, state, zip, lat, lng, timezone,
  is_open_override, paused_until, busy_extra_minutes, default_prep_minutes,
  accepts_delivery, accepts_pickup, accepts_curbside, scheduling_days_ahead,
  lead_time_minutes, max_orders_per_slot, auto_accept, auto_cancel_minutes,
  pay_at_store, pickup_tipping) on public.locations to authenticated;
-- Staff pause the store / add busy minutes through this function only
-- (a row policy would let them edit every column).
create or replace function public.set_location_busy(
  lid uuid,
  override public.open_override,
  until timestamptz default null,
  extra_minutes int default 0
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.can_access_location(lid, 'staff') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if extra_minutes < 0 or extra_minutes > 120 then
    raise exception 'extra_minutes must be 0-120' using errcode = '22023';
  end if;
  update public.locations
     set is_open_override = override, paused_until = until,
         busy_extra_minutes = extra_minutes
   where id = lid;
end;
$$;
revoke execute on function public.set_location_busy from public, anon;
grant execute on function public.set_location_busy to authenticated;

-- Hours / zones / fees: public read for live restaurants; managers write.
do $$
declare t text;
begin
  foreach t in array array['opening_hours', 'special_hours', 'delivery_zones', 'fees'] loop
    execute format($f$
      create policy %1$s_select on public.%1$s for select to anon, authenticated
        using (public.is_live_restaurant(public.location_restaurant(location_id))
               or public.can_access_location(location_id));
      create policy %1$s_write on public.%1$s for all to authenticated
        using (public.can_access_location(location_id, 'manager'))
        with check (public.can_access_location(location_id, 'manager'));
    $f$, t);
  end loop;
end;
$$;

-- Members: see your own memberships and your restaurant's team; owners manage.
create policy members_select on public.restaurant_members
  for select to authenticated
  using (user_id = (select auth.uid()) or public.is_member(restaurant_id, 'manager'));
create policy members_insert_owner on public.restaurant_members
  for insert to authenticated with check (public.is_member(restaurant_id, 'owner'));
create policy members_update_owner on public.restaurant_members
  for update to authenticated
  using (public.is_member(restaurant_id, 'owner'))
  with check (public.is_member(restaurant_id, 'owner'));
create policy members_delete_owner on public.restaurant_members
  for delete to authenticated using (public.is_member(restaurant_id, 'owner'));
-- PIN hashes never leave the database.
revoke select on public.restaurant_members from authenticated, anon;
grant select (id, restaurant_id, user_id, role, location_ids, active, created_at, updated_at)
  on public.restaurant_members to authenticated;
