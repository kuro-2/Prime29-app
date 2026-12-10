-- P7: polygon zones + outlines, delivery updates move the order, slot
-- throttling, promotion stats.
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(12);

insert into auth.users (id, email) values
  ('a7000000-0000-0000-0000-000000000001', 'mgr7@example.test'),
  ('a7000000-0000-0000-0000-000000000002', 'eater7@example.test');
insert into restaurants (id, name, slug, status) values
  ('17000000-0000-0000-0000-000000000001', 'Zone Grill', 'zone-grill', 'live');
insert into locations (id, restaurant_id, name, line1, city, state, zip, lat, lng, max_orders_per_slot) values
  ('27000000-0000-0000-0000-000000000001', '17000000-0000-0000-0000-000000000001', 'Z1', '1 E St', 'Hoboken', 'NJ', '07030', 40.744, -74.032, 2);
insert into restaurant_members (restaurant_id, user_id, role) values
  ('17000000-0000-0000-0000-000000000001', 'a7000000-0000-0000-0000-000000000001', 'manager');
insert into promotions (id, restaurant_id, name, code, type, value) values
  ('77000000-0000-0000-0000-000000000001', '17000000-0000-0000-0000-000000000001', 'Ten off', 'TEN', 'percent_off', 1000);
insert into orders (id, user_id, restaurant_id, location_id, mode, status, payment_status, total_cents, idempotency_key, created_at) values
  ('47000000-0000-0000-0000-000000000001', 'a7000000-0000-0000-0000-000000000002', '17000000-0000-0000-0000-000000000001',
   '27000000-0000-0000-0000-000000000001', 'delivery', 'ready', 'succeeded', 3000, 'z-1', now()),
  ('47000000-0000-0000-0000-000000000002', 'a7000000-0000-0000-0000-000000000002', '17000000-0000-0000-0000-000000000001',
   '27000000-0000-0000-0000-000000000001', 'pickup', 'placed', 'succeeded', 2000, 'z-2', now());
insert into promotion_redemptions (promotion_id, order_id, user_id, discount_cents) values
  ('77000000-0000-0000-0000-000000000001', '47000000-0000-0000-0000-000000000001', 'a7000000-0000-0000-0000-000000000002', 300);

-- Throttling: 2 orders already in this slot, max 2.
select is(slot_is_full('27000000-0000-0000-0000-000000000001', now()), true, 'slot full at the max');
select is(slot_is_full('27000000-0000-0000-0000-000000000001', now() + interval '2 hours'), false, 'later slot is open');

-- Delivery courier updates drive the state machine.
select is(apply_delivery_update('47000000-0000-0000-0000-000000000001', 'assigned', 'dd-1', 'https://track.example/1',
  '{"name": "Ana", "lat": 40.74, "lng": -74.03}')::text, 'ready', 'assignment keeps it ready');
select is((select driver_snapshot ->> 'name' from orders where id = '47000000-0000-0000-0000-000000000001'), 'Ana', 'driver recorded');
select is(apply_delivery_update('47000000-0000-0000-0000-000000000001', 'picked_up', null, null, '{"lat": 40.75}')::text,
  'out_for_delivery', 'pickup by courier → out for delivery');
select is((select driver_snapshot ->> 'name' from orders where id = '47000000-0000-0000-0000-000000000001'), 'Ana', 'driver merged, not replaced');
select is(apply_delivery_update('47000000-0000-0000-0000-000000000001', 'delivered')::text, 'delivered', 'drop-off → delivered');

-- Manager draws a zone; outline comes back as [lat, lng] points.
set local role authenticated;
set local request.jwt.claims = '{"sub": "a7000000-0000-0000-0000-000000000001", "role": "authenticated"}';
create temp table z as select upsert_polygon_zone('27000000-0000-0000-0000-000000000001',
  '[[40.75, -74.04], [40.75, -74.02], [40.73, -74.02], [40.73, -74.04]]', 399, 1500, 5, 'Downtown', 'doordash') as id;
select is((select provider::text from location_zones('27000000-0000-0000-0000-000000000001') where id = (select id from z)), 'doordash', 'zone saved with provider');
select is((select jsonb_array_length(points) from location_zones('27000000-0000-0000-0000-000000000001') where id = (select id from z)), 5, 'closed ring returned');
select throws_ok($$ select upsert_polygon_zone('27000000-0000-0000-0000-000000000001', '[[40.75, -74.04], [40.75, -74.02]]', 0) $$,
  '22023', 'Draw at least 3 points', 'needs 3 points');
select is((select discount_cents::int from promotion_stats('17000000-0000-0000-0000-000000000001') where promotion_id = '77000000-0000-0000-0000-000000000001'),
  300, 'promotion discount cost');

set local request.jwt.claims = '{"sub": "a7000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*)::int from promotion_stats('17000000-0000-0000-0000-000000000001')), 0, 'customers see no stats');

select * from finish();
rollback;
