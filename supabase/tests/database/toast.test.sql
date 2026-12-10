-- P7.5 Toast: outbox on pay/cancel, backoff → dead + loud alert, retry,
-- status from Toast, menu import add/update/remove, multi-location
-- matching, stock, read-only guard.
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(27);

insert into auth.users (id, email) values
  ('a8000000-0000-0000-0000-000000000001', 'owner8@example.test'),
  ('a8000000-0000-0000-0000-000000000002', 'eater8@example.test');
insert into restaurants (id, name, slug, status) values
  ('18000000-0000-0000-0000-000000000001', 'Toast Pies', 'toast-pies', 'live');
insert into locations (id, restaurant_id, name, line1, city, state, zip, lat, lng, pos_provider, created_at) values
  ('28000000-0000-0000-0000-000000000001', '18000000-0000-0000-0000-000000000001', 'T1', '1 A St', 'Hoboken', 'NJ', '07030', 40.74, -74.03, 'toast', now() - interval '1 day'),
  ('28000000-0000-0000-0000-000000000002', '18000000-0000-0000-0000-000000000001', 'T2', '2 B St', 'Hoboken', 'NJ', '07030', 40.75, -74.03, 'toast', now());
insert into restaurant_members (restaurant_id, user_id, role) values
  ('18000000-0000-0000-0000-000000000001', 'a8000000-0000-0000-0000-000000000001', 'owner');
insert into toast_location_links (location_id, restaurant_guid, status, created_at) values
  ('28000000-0000-0000-0000-000000000001', 'b8000000-0000-0000-0000-000000000001', 'live', now() - interval '1 day'),
  ('28000000-0000-0000-0000-000000000002', 'b8000000-0000-0000-0000-000000000002', 'live', now());
insert into orders (id, user_id, restaurant_id, location_id, mode, status, payment_status, total_cents, idempotency_key) values
  ('48000000-0000-0000-0000-000000000001', 'a8000000-0000-0000-0000-000000000002', '18000000-0000-0000-0000-000000000001',
   '28000000-0000-0000-0000-000000000001', 'pickup', 'pending_payment', 'requires_payment', 2000, 't-1'),
  ('48000000-0000-0000-0000-000000000002', 'a8000000-0000-0000-0000-000000000002', '18000000-0000-0000-0000-000000000001',
   '28000000-0000-0000-0000-000000000001', 'delivery', 'pending_payment', 'requires_payment', 3000, 't-2');

-- Paid → create job.
update orders set status = 'placed', payment_status = 'succeeded' where id in
  ('48000000-0000-0000-0000-000000000001', '48000000-0000-0000-0000-000000000002');
select is((select count(*)::int from pos_sync_jobs where kind = 'create_order'), 2, 'paid orders queue a Toast create');
select is((select pos_sync_status from orders where id = '48000000-0000-0000-0000-000000000001'), 'pending', 'order marked pending');

-- Worker: claim, fail with backoff.
create temp table c1 as select * from claim_pos_jobs(10);
select is((select count(*)::int from c1), 2, 'worker claims due jobs');
select is((select count(*)::int from claim_pos_jobs(10)), 0, 'claimed jobs are leased');
select is(finish_pos_job((select id from c1 where order_id = '48000000-0000-0000-0000-000000000002'), false, null, null, 'HTTP 500'),
  'failed', 'first failure retries');
select ok((select next_attempt_at between now() + interval '25 seconds' and now() + interval '35 seconds'
             from pos_sync_jobs where order_id = '48000000-0000-0000-0000-000000000002'), 'retry in 30 s');

-- Success stores the Toast GUIDs.
select is(finish_pos_job((select id from c1 where order_id = '48000000-0000-0000-0000-000000000001'), true,
  'c8000000-0000-0000-0000-000000000001', 'd8000000-0000-0000-0000-000000000001'), 'succeeded', 'success');
select is((select array[pos_sync_status, toast_order_guid::text] from orders where id = '48000000-0000-0000-0000-000000000001'),
  array['synced', 'c8000000-0000-0000-0000-000000000001'], 'order synced with Toast GUID');

-- Sixth failure → dead, order failed, managers alerted.
update pos_sync_jobs set attempts = 6, status = 'running' where order_id = '48000000-0000-0000-0000-000000000002';
select is(finish_pos_job((select id from pos_sync_jobs where order_id = '48000000-0000-0000-0000-000000000002'), false, null, null, 'HTTP 400 bad item'),
  'dead', 'gives up after 6 tries');
select is((select pos_sync_status from orders where id = '48000000-0000-0000-0000-000000000002'), 'failed', 'order flagged failed');
select is((select count(*)::int from notifications_outbox where template = 'merchant_pos_sync_failed'), 2, 'owner gets push + email');

-- Manager retry resets it.
set local role authenticated;
set local request.jwt.claims = '{"sub": "a8000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select lives_ok($$ select retry_pos_sync('48000000-0000-0000-0000-000000000002') $$, 'manager can retry');
reset role;
select is((select array[status, attempts::text] from pos_sync_jobs where order_id = '48000000-0000-0000-0000-000000000002'),
  array['pending', '0'], 'job requeued');

-- Cancel after sync → void job; cancel before send → create dropped.
select lives_ok($$ select transition_order('48000000-0000-0000-0000-000000000001', 'rejected', null, 'staff', 'Closed early') $$, 'store rejects');
select is((select count(*)::int from pos_sync_jobs where order_id = '48000000-0000-0000-0000-000000000001' and kind = 'void_order'), 1, 'synced order gets a void');
select lives_ok($$ select transition_order('48000000-0000-0000-0000-000000000002', 'rejected', null, 'staff', 'x') $$, 'reject unsent');
select is((select status from pos_sync_jobs where order_id = '48000000-0000-0000-0000-000000000002' and kind = 'create_order'), 'cancelled', 'unsent create is dropped');

-- Status from Toast walks the state machine.
insert into orders (id, user_id, restaurant_id, location_id, mode, status, payment_status, total_cents, idempotency_key) values
  ('48000000-0000-0000-0000-000000000003', 'a8000000-0000-0000-0000-000000000002', '18000000-0000-0000-0000-000000000001',
   '28000000-0000-0000-0000-000000000001', 'pickup', 'placed', 'succeeded', 1500, 't-3');
select is(apply_pos_status('48000000-0000-0000-0000-000000000003', 'ready')::text, 'ready', 'Toast ready → accepted, preparing, ready');
select is((select count(*)::int from order_events where order_id = '48000000-0000-0000-0000-000000000003' and actor_role = 'pos'), 3, 'logged as pos');

-- Menu import: primary location.
create temp table r1 as select toast_apply_menu('28000000-0000-0000-0000-000000000001', $json$
{"modifier_groups": [{"guid": "e8000000-0000-0000-0000-000000000001", "name": "Size", "min": 1, "max": 1,
   "options": [{"guid": "e8000000-0000-0000-0000-000000000002", "name": "Large", "price_cents": 300}]}],
 "menus": [{"guid": "e8000000-0000-0000-0000-000000000010", "name": "Main", "groups": [
   {"guid": "e8000000-0000-0000-0000-000000000020", "name": "Pizza", "items": [
     {"guid": "e8000000-0000-0000-0000-000000000030", "name": "Margherita", "price_cents": 1499, "multi_location_id": "ML-1",
      "modifier_groups": ["e8000000-0000-0000-0000-000000000001"]},
     {"guid": "e8000000-0000-0000-0000-000000000031", "name": "Pepperoni", "price_cents": 1699}]}]}]}
$json$::jsonb) as r;
select is((select (r ->> 'added')::int from r1), 6, 'menu, group, 2 items, modifier group, option added');
create temp table marg as select prime29_id as id from toast_entity_map where toast_guid = 'e8000000-0000-0000-0000-000000000030';
select is((select count(*)::int from item_modifier_groups where item_id = (select id from marg)), 1, 'item linked to its options');

-- Second location: same dish via multiLocationId, its own price.
select toast_apply_menu('28000000-0000-0000-0000-000000000002', $json$
{"menus": [{"guid": "f8000000-0000-0000-0000-000000000010", "name": "Main", "groups": [
   {"guid": "f8000000-0000-0000-0000-000000000020", "name": "Pizza", "items": [
     {"guid": "f8000000-0000-0000-0000-000000000030", "name": "Margherita", "price_cents": 1599, "multi_location_id": "ML-1"}]}]}]}
$json$::jsonb);
select is((select count(*)::int from items where restaurant_id = '18000000-0000-0000-0000-000000000001' and name = 'Margherita'), 1, 'shared dish not duplicated');
select is((select price_cents from item_location_overrides where item_id = (select id from marg) and location_id = '28000000-0000-0000-0000-000000000002'),
  1599, 'second store keeps its own price');

-- Re-import without Pepperoni → deactivated, not deleted.
select toast_apply_menu('28000000-0000-0000-0000-000000000001', $json$
{"menus": [{"guid": "e8000000-0000-0000-0000-000000000010", "name": "Main", "groups": [
   {"guid": "e8000000-0000-0000-0000-000000000020", "name": "Pizza", "items": [
     {"guid": "e8000000-0000-0000-0000-000000000030", "name": "Margherita", "price_cents": 1549, "multi_location_id": "ML-1"}]}]}]}
$json$::jsonb);
select is((select array[active::text, base_price_cents::text] from items where name = 'Pepperoni'), array['false', '1699'], 'removed item deactivated');

-- Stock.
select toast_apply_stock('28000000-0000-0000-0000-000000000001', '[{"guid": "e8000000-0000-0000-0000-000000000030", "status": "OUT_OF_STOCK"}]', true);
select is((select sold_out_until from item_location_overrides where item_id = (select id from marg) and location_id = '28000000-0000-0000-0000-000000000001'),
  'infinity'::timestamptz, 'out of stock from Toast');

-- Toast-managed fields are read-only for staff.
grant select on marg to authenticated;
set local role authenticated;
set local request.jwt.claims = '{"sub": "a8000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select throws_ok($$ update items set base_price_cents = 1 where id = (select id from marg) $$, '22023', null, 'price is managed in Toast');
select lives_ok($$ update items set badges = '{popular}' where id = (select id from marg) $$, 'badges stay editable');

select * from finish();
rollback;
