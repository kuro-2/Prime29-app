-- P6 · Merchant: onboarding RPCs, staff PINs, go-live review, realtime menu.

-- --------------------------------------------------------- create_restaurant
-- A signed-in user creates a draft restaurant and becomes its owner.
create or replace function public.create_restaurant(
  p_name text,
  p_cuisine text[] default '{}',
  p_price_level smallint default 2
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  base text;
  candidate text;
  n int := 1;
  rid uuid;
begin
  if uid is null then
    raise exception 'sign in first' using errcode = '42501';
  end if;
  if coalesce(trim(p_name), '') = '' or char_length(p_name) > 80 then
    raise exception 'Enter a restaurant name' using errcode = '22023';
  end if;
  -- Slug from the name: "Tony's Pizza" → tonys-pizza, then -2, -3…
  base := trim(both '-' from regexp_replace(lower(replace(p_name, '''', '')), '[^a-z0-9]+', '-', 'g'));
  if base = '' then base := 'restaurant'; end if;
  candidate := base;
  while exists (select 1 from public.restaurants where slug = candidate) loop
    n := n + 1;
    candidate := base || '-' || n;
  end loop;

  insert into public.restaurants (name, slug, cuisine, price_level, status)
  values (trim(p_name), candidate, coalesce(p_cuisine, '{}'), p_price_level, 'draft')
  returning id into rid;
  insert into public.restaurant_members (restaurant_id, user_id, role)
  values (rid, uid, 'owner');
  insert into public.audit_log (restaurant_id, actor_user_id, action, entity, entity_id)
  values (rid, uid, 'restaurant.create', 'restaurant', rid);
  return rid;
end;
$$;
revoke execute on function public.create_restaurant from public, anon;
grant execute on function public.create_restaurant to authenticated;

-- ------------------------------------------------------------ go-live review
-- Owners submit a draft once the checklist passes; platform admins approve.
create or replace function public.go_live_checklist(p_restaurant uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'location', exists (select 1 from public.locations where restaurant_id = p_restaurant),
    'hours', exists (select 1 from public.opening_hours h join public.locations l on l.id = h.location_id
                     where l.restaurant_id = p_restaurant),
    'menu', exists (select 1 from public.items where restaurant_id = p_restaurant and active),
    'delivery_or_pickup', exists (
      select 1 from public.locations l
      where l.restaurant_id = p_restaurant
        and (l.accepts_pickup or l.accepts_curbside
             or (l.accepts_delivery and exists (select 1 from public.delivery_zones z where z.location_id = l.id)))),
    'payouts', coalesce((select stripe_charges_enabled from public.restaurants where id = p_restaurant), false)
  )
  where public.is_member(p_restaurant, 'manager');
$$;
grant execute on function public.go_live_checklist to authenticated;

create or replace function public.submit_for_review(p_restaurant uuid)
returns public.restaurant_status
language plpgsql
security definer
set search_path = ''
as $$
declare
  c jsonb := public.go_live_checklist(p_restaurant);
begin
  if not public.is_member(p_restaurant, 'owner') then
    raise exception 'only owners can submit' using errcode = '42501';
  end if;
  if c is null or not (
    (c ->> 'location')::boolean and (c ->> 'hours')::boolean
    and (c ->> 'menu')::boolean and (c ->> 'delivery_or_pickup')::boolean
  ) then
    raise exception 'Finish the checklist first' using errcode = '22023';
  end if;
  update public.restaurants set status = 'pending' where id = p_restaurant and status = 'draft';
  insert into public.audit_log (restaurant_id, actor_user_id, action, entity, entity_id)
  values (p_restaurant, (select auth.uid()), 'restaurant.submit', 'restaurant', p_restaurant);
  return (select status from public.restaurants where id = p_restaurant);
end;
$$;
revoke execute on function public.submit_for_review from public, anon;
grant execute on function public.submit_for_review to authenticated;

-- Platform admins carry app_metadata.platform_admin = true (set server-side).
create or replace function public.is_platform_admin()
returns boolean
language sql
stable
set search_path = ''
as $$
  select coalesce(((select auth.jwt()) -> 'app_metadata' ->> 'platform_admin')::boolean, false);
$$;

create or replace function public.set_restaurant_status(p_restaurant uuid, p_status public.restaurant_status)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if not public.is_platform_admin() then
    raise exception 'platform admins only' using errcode = '42501';
  end if;
  update public.restaurants set status = p_status where id = p_restaurant;
  insert into public.audit_log (restaurant_id, actor_user_id, action, entity, entity_id, after)
  values (p_restaurant, (select auth.uid()), 'restaurant.status', 'restaurant', p_restaurant,
          jsonb_build_object('status', p_status));
end;
$$;
revoke execute on function public.set_restaurant_status from public, anon;
grant execute on function public.set_restaurant_status to authenticated;

-- ---------------------------------------------------------------- staff PIN
-- 4-digit PIN for quick switching on a shared tablet. Stored as bcrypt in
-- restaurant_members.pin_hash, which clients can never select.
create or replace function public.set_my_pin(p_restaurant uuid, p_pin text)
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
  if p_pin !~ '^\d{4}$' then
    raise exception 'PIN must be 4 digits' using errcode = '22023';
  end if;
  update public.restaurant_members
     set pin_hash = extensions.crypt(p_pin, extensions.gen_salt('bf'))
   where restaurant_id = p_restaurant and user_id = (select auth.uid()) and active;
  if not found then
    raise exception 'not a member' using errcode = '42501';
  end if;
end;
$$;

-- Returns who the PIN belongs to (for "acting as" on a shared device).
create or replace function public.check_pin(p_restaurant uuid, p_pin text)
returns table (user_id uuid, role public.member_role, name text)
language sql
stable
security definer
set search_path = ''
as $$
  select m.user_id, m.role, coalesce(p.full_name, p.email, 'Team member')
  from public.restaurant_members m
  left join public.profiles p on p.id = m.user_id
  where public.is_member(p_restaurant)
    and m.restaurant_id = p_restaurant and m.active and m.pin_hash is not null
    and m.pin_hash = extensions.crypt(p_pin, m.pin_hash)
  limit 1;
$$;
revoke execute on function public.set_my_pin, public.check_pin from public, anon;
grant execute on function public.set_my_pin, public.check_pin to authenticated;

-- --------------------------------------------------------- my_memberships
-- Restaurants and locations the signed-in user works at, with role.
create or replace function public.my_memberships()
returns table (
  restaurant_id uuid, restaurant_name text, restaurant_status public.restaurant_status,
  role public.member_role, location_id uuid, location_name text, timezone text
)
language sql
stable
security definer
set search_path = ''
as $$
  select r.id, r.name, r.status, m.role, l.id, l.name, l.timezone
  from public.restaurant_members m
  join public.restaurants r on r.id = m.restaurant_id
  left join public.locations l on l.restaurant_id = r.id
    and (m.location_ids is null or l.id = any (m.location_ids))
  where m.user_id = (select auth.uid()) and m.active
  order by r.name, l.name;
$$;
revoke execute on function public.my_memberships from public, anon;
grant execute on function public.my_memberships to authenticated;

-- Members can read customer profile names for their orders via the order's
-- customer_snapshot (no profile access needed).

-- ---------------------------------------------------- realtime menu changes
-- The customer app refreshes a restaurant page when its menu or store state
-- changes; RLS still applies to every change event.
alter publication supabase_realtime add table
  public.items, public.item_location_overrides, public.modifiers,
  public.categories, public.locations;

-- ------------------------------------------------------------ radius zones
-- Managers create a circular delivery zone around the store (miles).
create or replace function public.upsert_radius_zone(
  p_location uuid,
  p_miles numeric,
  p_fee_cents int,
  p_min_order_cents int default 0,
  p_extra_minutes int default 0,
  p_name text default null,
  p_zone uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  l public.locations;
  zid uuid;
  v_area extensions.geography;
begin
  if not public.can_access_location(p_location, 'manager') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if p_miles <= 0 or p_miles > 30 then
    raise exception 'Radius must be between 0 and 30 miles' using errcode = '22023';
  end if;
  select * into l from public.locations where id = p_location;
  v_area := extensions.st_buffer(
    extensions.st_setsrid(extensions.st_makepoint(l.lng, l.lat), 4326)::extensions.geography,
    (p_miles * 1609.344)::float8
  );
  if p_zone is null then
    insert into public.delivery_zones (location_id, name, area, fee_cents, min_order_cents, extra_minutes)
    values (p_location, coalesce(p_name, p_miles || ' mi'), v_area, p_fee_cents, p_min_order_cents, p_extra_minutes)
    returning id into zid;
  else
    update public.delivery_zones
       set area = v_area, fee_cents = p_fee_cents, min_order_cents = p_min_order_cents,
           extra_minutes = p_extra_minutes, name = coalesce(p_name, name)
     where id = p_zone and location_id = p_location
    returning id into zid;
  end if;
  return zid;
end;
$$;
revoke execute on function public.upsert_radius_zone from public, anon;
grant execute on function public.upsert_radius_zone to authenticated;
