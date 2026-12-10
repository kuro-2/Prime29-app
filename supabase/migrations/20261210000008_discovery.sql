-- P3 · Discovery: open/closed status in the store's timezone, delivery-zone
-- eligibility, pickup distance, active menus and typo-tolerant search.

-- Opening ranges of one local calendar day, as local timestamps. Special
-- hours replace regular hours for that date; closes <= opens runs past midnight.
create or replace function public.day_ranges(lid uuid, d date)
returns table (opens_at timestamp, closes_at timestamp)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare sp record;
begin
  select * into sp from public.special_hours s where s.location_id = lid and s.date = d limit 1;
  if found then
    if sp.closed then return; end if;
    opens_at := d + sp.opens;
    closes_at := d + sp.closes + case when sp.closes <= sp.opens then interval '1 day' else interval '0' end;
    return next;
    return;
  end if;
  return query
    select d + h.opens,
           d + h.closes + case when h.closes <= h.opens then interval '1 day' else interval '0' end
    from public.opening_hours h
    where h.location_id = lid and h.weekday = extract(dow from d)::int
    order by h.opens;
end;
$$;

-- Regular schedule only (no overrides): open now? until when / next opening.
create or replace function public.schedule_status(lid uuid, at_time timestamptz)
returns table (is_open boolean, closes_at timestamptz, next_open_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  tz text;
  local_ts timestamp;
  r record;
  i int;
begin
  select l.timezone into tz from public.locations l where l.id = lid;
  if not found then return; end if;
  local_ts := at_time at time zone tz;
  is_open := false;
  closes_at := null;
  next_open_at := null;
  for i in -1..7 loop
    for r in select * from public.day_ranges(lid, local_ts::date + i) order by 1 loop
      if r.opens_at <= local_ts and local_ts < r.closes_at and not is_open then
        is_open := true;
        closes_at := r.closes_at at time zone tz;
      elsif r.opens_at > local_ts and next_open_at is null then
        next_open_at := r.opens_at at time zone tz;
      end if;
    end loop;
  end loop;
  return next;
end;
$$;

-- Is the location open at `at_time`? When open: until when. When closed:
-- when it next opens (within 7 days). Honours pause / closed overrides.
create or replace function public.location_status(lid uuid, at_time timestamptz default now())
returns table (is_open boolean, closes_at timestamptz, next_open_at timestamptz)
language plpgsql
stable
security definer
set search_path = ''
as $$
declare
  loc record;
  s record;
  after_pause record;
begin
  select l.is_open_override, l.paused_until into loc from public.locations l where l.id = lid;
  if not found then return; end if;
  select * into s from public.schedule_status(lid, at_time);

  if loc.is_open_override = 'closed' then
    is_open := false; closes_at := null; next_open_at := null;
  elsif loc.is_open_override = 'paused' and (loc.paused_until is null or loc.paused_until > at_time) then
    is_open := false; closes_at := null; next_open_at := null;
    if loc.paused_until is not null then
      select * into after_pause from public.schedule_status(lid, loc.paused_until);
      next_open_at := case when after_pause.is_open then loc.paused_until else after_pause.next_open_at end;
    end if;
  else
    is_open := s.is_open; closes_at := s.closes_at; next_open_at := s.next_open_at;
  end if;
  return next;
end;
$$;

-- Menus orderable right now (menus with no schedule are always available).
create or replace function public.active_menu_ids(lid uuid, at_time timestamptz default now())
returns setof uuid
language sql
stable
security definer
set search_path = ''
as $$
  with loc as (
    select l.restaurant_id, (at_time at time zone l.timezone) as local_ts
    from public.locations l where l.id = lid
  )
  select m.id
  from public.menus m, loc
  where m.restaurant_id = loc.restaurant_id and m.active
    and (
      not exists (select 1 from public.menu_schedules s where s.menu_id = m.id)
      or exists (
        select 1 from public.menu_schedules s
        where s.menu_id = m.id
          and s.weekday = extract(dow from loc.local_ts)::int
          and loc.local_ts::time >= s.starts and loc.local_ts::time < s.ends
      )
    );
$$;

-- Locations of live restaurants available to an address/point.
-- delivery: the cheapest active zone covering the point; pickup/curbside:
-- every location within `radius_miles`, nearest first.
create or replace function public.discover_locations(
  p_lat double precision,
  p_lng double precision,
  p_mode public.fulfillment_mode default 'delivery',
  radius_miles double precision default 15
)
returns table (
  location_id uuid,
  restaurant_id uuid,
  distance_miles double precision,
  zone_id uuid,
  delivery_fee_cents int,
  delivery_min_cents int,
  eta_min int,
  eta_max int,
  is_open boolean,
  closes_at timestamptz,
  next_open_at timestamptz
)
language sql
stable
security definer
set search_path = ''
as $$
  with pt as (
    select extensions.st_setsrid(extensions.st_makepoint(p_lng, p_lat), 4326)::extensions.geography as g
  ),
  candidates as (
    select l.*, extensions.st_distance(l.location, pt.g) / 1609.344 as miles
    from public.locations l
    join public.restaurants r on r.id = l.restaurant_id and r.status = 'live',
    pt
    where case p_mode
      when 'delivery' then l.accepts_delivery
      when 'pickup' then l.accepts_pickup
      else l.accepts_curbside
    end
  ),
  zoned as (
    select distinct on (c.id) c.id, z.id as zone_id, z.fee_cents, z.min_order_cents, z.extra_minutes
    from candidates c
    join public.delivery_zones z on z.location_id = c.id and z.active, pt
    where p_mode = 'delivery' and extensions.st_covers(z.area, pt.g)
    order by c.id, z.fee_cents, z.min_order_cents
  )
  select
    c.id, c.restaurant_id, round(c.miles::numeric, 1)::double precision,
    z.zone_id, z.fee_cents, z.min_order_cents,
    c.default_prep_minutes + c.busy_extra_minutes
      + case when p_mode = 'delivery' then 10 + coalesce(z.extra_minutes, 0) else 0 end,
    c.default_prep_minutes + c.busy_extra_minutes
      + case when p_mode = 'delivery' then 20 + coalesce(z.extra_minutes, 0) else 10 end,
    s.is_open, s.closes_at, s.next_open_at
  from candidates c
  left join zoned z on z.id = c.id
  cross join lateral public.location_status(c.id) s
  where (p_mode = 'delivery' and z.zone_id is not null)
     or (p_mode <> 'delivery' and c.miles <= radius_miles)
  order by s.is_open desc, c.miles;
$$;

-- Typo-tolerant search across restaurants, cuisines and dishes (pg_trgm).
create or replace function public.search_catalog(q text, max_results int default 30)
returns table (kind text, restaurant_id uuid, item_id uuid, name text, score real)
language sql
stable
security definer
set search_path = ''
as $$
  with term as (select lower(trim(q)) as t)
  select * from (
    select 'restaurant'::text, r.id, null::uuid, r.name,
           greatest(extensions.similarity(lower(r.name), term.t),
                    case when lower(r.name) like '%' || term.t || '%' then 0.9 else 0 end,
                    case when exists (select 1 from unnest(r.cuisine) c where lower(c) like term.t || '%')
                         then 0.8 else 0 end)::real
    from public.restaurants r, term
    where r.status = 'live'
    union all
    select 'item'::text, i.restaurant_id, i.id, i.name,
           greatest(extensions.similarity(lower(i.name), term.t),
                    case when lower(i.name) like '%' || term.t || '%' then 0.85 else 0 end)::real
    from public.items i
    join public.restaurants r on r.id = i.restaurant_id and r.status = 'live', term
    where i.active
  ) s(kind, restaurant_id, item_id, name, score)
  where length((select t from term)) >= 2 and score >= 0.3
  order by score desc, name
  limit max_results;
$$;

grant execute on function public.location_status, public.active_menu_ids,
  public.discover_locations, public.search_catalog to anon, authenticated;
revoke execute on function public.day_ranges, public.schedule_status from anon, authenticated, public;
