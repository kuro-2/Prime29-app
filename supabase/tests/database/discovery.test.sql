-- Discovery functions: hours (incl. overnight & special), pause, zones, search.
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(14);

insert into restaurants (id, name, slug, status, cuisine) values
  ('11000000-0000-0000-0000-000000000001', 'Zeta Pizzeria', 'zeta-pizzeria', 'live', '{Pizza}'),
  ('11000000-0000-0000-0000-000000000002', 'Hidden Draft', 'hidden-draft', 'draft', '{Pizza}');
insert into locations (id, restaurant_id, name, line1, city, state, zip, lat, lng, timezone, accepts_curbside) values
  ('21000000-0000-0000-0000-000000000001', '11000000-0000-0000-0000-000000000001', 'Z1', '1 A St', 'Denver', 'CO', '80202', 39.7392, -104.9903, 'America/Denver', false),
  ('21000000-0000-0000-0000-000000000002', '11000000-0000-0000-0000-000000000002', 'H1', '2 A St', 'Denver', 'CO', '80202', 39.7393, -104.9904, 'America/Denver', false);
-- Every day 11:00–02:00 (overnight).
insert into opening_hours (location_id, weekday, opens, closes)
select '21000000-0000-0000-0000-000000000001', d, '11:00', '02:00' from generate_series(0, 6) d;
insert into special_hours (location_id, date, closed) values
  ('21000000-0000-0000-0000-000000000001', '2030-07-04', true);
insert into delivery_zones (location_id, name, area, fee_cents, min_order_cents) values
  ('21000000-0000-0000-0000-000000000001', 'Near',
   st_buffer(st_setsrid(st_makepoint(-104.9903, 39.7392), 4326)::geography, 3000)::geography(polygon, 4326), 199, 1000),
  ('21000000-0000-0000-0000-000000000002', 'Near',
   st_buffer(st_setsrid(st_makepoint(-104.9903, 39.7392), 4326)::geography, 3000)::geography(polygon, 4326), 0, 0);
insert into items (restaurant_id, name, base_price_cents) values
  ('11000000-0000-0000-0000-000000000001', 'Pepperoni Pizza', 1499);
insert into menus (id, restaurant_id, name) values
  ('31000000-0000-0000-0000-000000000001', '11000000-0000-0000-0000-000000000001', 'Breakfast'),
  ('31000000-0000-0000-0000-000000000002', '11000000-0000-0000-0000-000000000001', 'All day');
insert into menu_schedules (menu_id, weekday, starts, ends)
select '31000000-0000-0000-0000-000000000001', d, '08:00', '11:00' from generate_series(0, 6) d;

-- 2030-07-02 is a Tuesday. Denver is UTC-6 in July.
select is((select is_open from location_status('21000000-0000-0000-0000-000000000001', '2030-07-02 18:00Z')),
  true, 'open at noon local');
select is((select closes_at from location_status('21000000-0000-0000-0000-000000000001', '2030-07-02 18:00Z')),
  '2030-07-03 08:00Z'::timestamptz, 'closes at 2 AM local next day');
select is((select is_open from location_status('21000000-0000-0000-0000-000000000001', '2030-07-03 07:00Z')),
  true, 'still open at 1 AM local (overnight range from previous day)');
select is((select is_open from location_status('21000000-0000-0000-0000-000000000001', '2030-07-02 15:00Z')),
  false, 'closed at 9 AM local');
select is((select next_open_at from location_status('21000000-0000-0000-0000-000000000001', '2030-07-02 15:00Z')),
  '2030-07-02 17:00Z'::timestamptz, 'opens at 11 AM local');
select is((select is_open from location_status('21000000-0000-0000-0000-000000000001', '2030-07-04 19:00Z')),
  false, 'special hours: closed on July 4');

update locations set is_open_override = 'paused', paused_until = '2030-07-02 19:00Z'
 where id = '21000000-0000-0000-0000-000000000001';
select is((select is_open from location_status('21000000-0000-0000-0000-000000000001', '2030-07-02 18:00Z')),
  false, 'paused store is closed');
select is((select next_open_at from location_status('21000000-0000-0000-0000-000000000001', '2030-07-02 18:00Z')),
  '2030-07-02 19:00Z'::timestamptz, 'paused store reopens when the pause ends');
select is((select is_open from location_status('21000000-0000-0000-0000-000000000001', '2030-07-02 20:00Z')),
  true, 'pause has expired');
update locations set is_open_override = 'auto', paused_until = null
 where id = '21000000-0000-0000-0000-000000000001';

select is((select array_agg(m order by m) from active_menu_ids('21000000-0000-0000-0000-000000000001', '2030-07-02 15:00Z') m),
  array['31000000-0000-0000-0000-000000000001', '31000000-0000-0000-0000-000000000002']::uuid[],
  'breakfast menu active at 9 AM local');
select is((select array_agg(m) from active_menu_ids('21000000-0000-0000-0000-000000000001', '2030-07-02 20:00Z') m),
  array['31000000-0000-0000-0000-000000000002']::uuid[], 'only all-day menu at 2 PM local');

set local role anon;
select is((select count(*)::int from discover_locations(39.7400, -104.9910, 'delivery')
            where restaurant_id = '11000000-0000-0000-0000-000000000001'), 1,
  'address inside the zone can get delivery');
select is((select count(*)::int from discover_locations(39.9000, -104.9910, 'delivery')
            where restaurant_id::text like '11000000%'), 0,
  'address outside every zone gets no delivery; drafts never listed');
select is((select name from search_catalog('peperoni') where kind = 'item' limit 1),
  'Pepperoni Pizza', 'search is typo tolerant');
reset role;

select * from finish();
rollback;
