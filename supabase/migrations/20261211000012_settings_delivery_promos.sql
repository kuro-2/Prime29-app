-- P7 · Store settings, delivery providers, throttling, promotion stats.

-- ------------------------------------------------------------ polygon zones
-- Managers draw a zone on the map: p_points = [[lat, lng], ...] (≥ 3).
create or replace function public.upsert_polygon_zone(
  p_location uuid,
  p_points jsonb,
  p_fee_cents int,
  p_min_order_cents int default 0,
  p_extra_minutes int default 0,
  p_name text default null,
  p_provider public.delivery_provider default 'in_house',
  p_zone uuid default null
)
returns uuid
language plpgsql
security definer
set search_path = ''
as $$
declare
  n int := jsonb_array_length(p_points);
  ring text;
  v_area extensions.geography;
  zid uuid;
begin
  if not public.can_access_location(p_location, 'manager') then
    raise exception 'not allowed' using errcode = '42501';
  end if;
  if n < 3 or n > 200 then
    raise exception 'Draw at least 3 points' using errcode = '22023';
  end if;
  -- WKT is lng lat; close the ring with the first point.
  select string_agg((p ->> 1) || ' ' || (p ->> 0), ', ' order by i)
    into ring
  from jsonb_array_elements(p_points || jsonb_build_array(p_points -> 0)) with ordinality as t(p, i);
  v_area := extensions.st_makevalid(extensions.st_geomfromtext('POLYGON((' || ring || '))', 4326))::extensions.geography;
  if extensions.geometrytype(v_area::extensions.geometry) <> 'POLYGON' then
    raise exception 'That shape crosses itself. Redraw it.' using errcode = '22023';
  end if;
  if p_zone is null then
    insert into public.delivery_zones
      (location_id, name, area, fee_cents, min_order_cents, extra_minutes, provider)
    values (p_location, coalesce(p_name, 'Zone'), v_area, p_fee_cents, p_min_order_cents,
            p_extra_minutes, p_provider)
    returning id into zid;
  else
    update public.delivery_zones
       set area = v_area, fee_cents = p_fee_cents, min_order_cents = p_min_order_cents,
           extra_minutes = p_extra_minutes, provider = p_provider, name = coalesce(p_name, name)
     where id = p_zone and location_id = p_location
    returning id into zid;
  end if;
  return zid;
end;
$$;
revoke execute on function public.upsert_polygon_zone from public, anon;
grant execute on function public.upsert_polygon_zone to authenticated;

-- Zones with their outline as [[lat, lng], ...] for the map editor.
create or replace function public.location_zones(p_location uuid)
returns table (
  id uuid, name text, fee_cents int, min_order_cents int, extra_minutes int,
  provider public.delivery_provider, active boolean, points jsonb
)
language sql
stable
security definer
set search_path = ''
as $$
  select z.id, z.name, z.fee_cents, z.min_order_cents, z.extra_minutes, z.provider, z.active,
         (select jsonb_agg(jsonb_build_array(c -> 1, c -> 0))
            from jsonb_array_elements(
              (extensions.st_asgeojson(z.area::extensions.geometry)::jsonb -> 'coordinates' -> 0)
            ) c)
  from public.delivery_zones z
  where z.location_id = p_location and public.can_access_location(p_location)
  order by z.created_at;
$$;
revoke execute on function public.location_zones from public, anon;
grant execute on function public.location_zones to authenticated;

-- ------------------------------------------------------------- deliveries
alter table public.orders
  add column if not exists delivery_status text,
  add column if not exists delivery_cost_cents int check (delivery_cost_cents >= 0);

-- Called by delivery_dispatch / delivery_webhook (service role). Records
-- the courier and moves the order along the state machine.
create or replace function public.apply_delivery_update(
  p_order uuid,
  p_status text,
  p_external_id text default null,
  p_tracking_url text default null,
  p_driver jsonb default null,
  p_cost_cents int default null
)
returns public.order_status
language plpgsql
security definer
set search_path = ''
as $$
declare
  o public.orders;
begin
  select * into o from public.orders where id = p_order for update;
  if not found then
    raise exception 'order not found' using errcode = 'P0002';
  end if;
  update public.orders
     set delivery_status = p_status,
         delivery_external_id = coalesce(p_external_id, delivery_external_id),
         delivery_tracking_url = coalesce(p_tracking_url, delivery_tracking_url),
         driver_snapshot = case when p_driver is null then driver_snapshot
                                else coalesce(driver_snapshot, '{}'::jsonb) || p_driver end,
         delivery_cost_cents = coalesce(p_cost_cents, delivery_cost_cents)
   where id = p_order;

  -- Courier picked it up → out for delivery; dropped off → delivered.
  if p_status = 'picked_up' and o.status = 'ready' then
    perform public.transition_order(p_order, 'out_for_delivery', null, 'system', 'Courier picked up', null);
  elsif p_status = 'delivered' and o.status in ('ready', 'out_for_delivery') then
    if o.status = 'ready' then
      perform public.transition_order(p_order, 'out_for_delivery', null, 'system', null, null);
    end if;
    perform public.transition_order(p_order, 'delivered', null, 'system', 'Courier delivered', null);
  end if;
  return (select status from public.orders where id = p_order);
end;
$$;
revoke execute on function public.apply_delivery_update from public, anon, authenticated;
grant execute on function public.apply_delivery_update to service_role;

-- ------------------------------------------------------------- throttling
-- Max orders per 15-minute slot (PRD §5.5). Counts live and paid orders
-- by their due slot (scheduled time, else placement time).
create or replace function public.slot_is_full(p_location uuid, p_at timestamptz)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select coalesce(
    (select count(*) >= l.max_orders_per_slot
       from public.orders o
      where o.location_id = l.id
        and o.status not in ('pending_payment', 'payment_failed', 'cancelled', 'rejected', 'refunded')
        and date_bin('15 minutes', coalesce(o.scheduled_for, o.created_at), timestamptz '2000-01-01')
            = date_bin('15 minutes', p_at, timestamptz '2000-01-01')),
    false)
  from public.locations l
  where l.id = p_location and l.max_orders_per_slot is not null;
$$;
revoke execute on function public.slot_is_full from public, anon, authenticated;
grant execute on function public.slot_is_full to service_role;

-- ------------------------------------------------------- promotion stats
-- Redemptions, discount cost and order revenue per promotion (managers);
-- cancelled/refunded orders don't count. Null bounds = all time.
create or replace function public.promotion_stats(
  p_restaurant uuid,
  p_from timestamptz default null,
  p_to timestamptz default null
)
returns table (promotion_id uuid, redemptions int, discount_cents bigint, revenue_cents bigint)
language sql
stable
security definer
set search_path = ''
as $$
  select p.id,
         count(o.id)::int,
         coalesce(sum(r.discount_cents) filter (where o.id is not null), 0)::bigint,
         coalesce(sum(o.total_cents - o.refunded_cents), 0)::bigint
  from public.promotions p
  left join public.promotion_redemptions r on r.promotion_id = p.id
    and (p_from is null or r.created_at >= p_from)
    and (p_to is null or r.created_at < p_to)
  left join public.orders o on o.id = r.order_id
    and o.status not in ('cancelled', 'rejected', 'refunded', 'payment_failed', 'pending_payment')
  where p.restaurant_id = p_restaurant and public.is_member(p_restaurant, 'manager')
  group by p.id;
$$;
revoke execute on function public.promotion_stats from public, anon;
grant execute on function public.promotion_stats to authenticated;
