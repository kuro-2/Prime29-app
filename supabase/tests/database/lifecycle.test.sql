-- Order lifecycle: allowed/blocked transitions, timestamps, loyalty
-- confirm/void, refunds queue, auto-cancel, curbside arrival.
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(20);

insert into auth.users (id, email) values
  ('a5000000-0000-0000-0000-000000000001', 'eater@example.test'),
  ('a5000000-0000-0000-0000-000000000002', 'cook@example.test');
insert into restaurants (id, name, slug, status) values
  ('15000000-0000-0000-0000-000000000001', 'Flow Diner', 'flow-diner', 'live');
insert into locations (id, restaurant_id, name, line1, city, state, zip, lat, lng, auto_cancel_minutes) values
  ('25000000-0000-0000-0000-000000000001', '15000000-0000-0000-0000-000000000001', 'F1', '1 C St', 'Hoboken', 'NJ', '07030', 40.74, -74.03, 8);
insert into restaurant_members (restaurant_id, user_id, role) values
  ('15000000-0000-0000-0000-000000000001', 'a5000000-0000-0000-0000-000000000002', 'staff');
insert into loyalty_programs (id, restaurant_id) values
  ('55000000-0000-0000-0000-000000000001', '15000000-0000-0000-0000-000000000001');
insert into loyalty_accounts (id, program_id, user_id) values
  ('65000000-0000-0000-0000-000000000001', '55000000-0000-0000-0000-000000000001', 'a5000000-0000-0000-0000-000000000001');
insert into loyalty_ledger (account_id, type, points, status, reason) values
  ('65000000-0000-0000-0000-000000000001', 'bonus', 1000, 'available', 'seed'),
  ('65000000-0000-0000-0000-000000000001', 'redeem_reserve', -300, 'reserved', 'r1'),
  ('65000000-0000-0000-0000-000000000001', 'earn_pending', 200, 'pending', 'o1');

insert into orders (id, user_id, restaurant_id, location_id, mode, status, payment_status, subtotal_cents, total_cents,
                    points_earned, reward_points, loyalty_account_id, idempotency_key) values
  ('45000000-0000-0000-0000-000000000001', 'a5000000-0000-0000-0000-000000000001', '15000000-0000-0000-0000-000000000001',
   '25000000-0000-0000-0000-000000000001', 'pickup', 'placed', 'succeeded', 2000, 2200, 200, 300,
   '65000000-0000-0000-0000-000000000001', 'life-1'),
  ('45000000-0000-0000-0000-000000000002', 'a5000000-0000-0000-0000-000000000001', '15000000-0000-0000-0000-000000000001',
   '25000000-0000-0000-0000-000000000001', 'delivery', 'placed', 'succeeded', 1500, 1800, 0, 0, null, 'life-2'),
  ('45000000-0000-0000-0000-000000000003', 'a5000000-0000-0000-0000-000000000001', '15000000-0000-0000-0000-000000000001',
   '25000000-0000-0000-0000-000000000001', 'pickup', 'placed', 'succeeded', 1000, 1100, 0, 0, null, 'life-3');

select is(member_role_for('a5000000-0000-0000-0000-000000000002', '25000000-0000-0000-0000-000000000001')::text, 'staff', 'member role resolved');
select is(member_role_for('a5000000-0000-0000-0000-000000000001', '25000000-0000-0000-0000-000000000001'), null, 'customers are not members');

-- Happy path (pickup) with loyalty capture/confirm.
select throws_ok($$ select transition_order('45000000-0000-0000-0000-000000000001', 'ready') $$, '22023', null, 'cannot skip accept');
select is(transition_order('45000000-0000-0000-0000-000000000001', 'accepted', null, 'staff', null, 15) ->> 'to', 'accepted', 'accept');
select ok((select promised_at > now() + interval '14 minutes' from orders where id = '45000000-0000-0000-0000-000000000001'), 'promised time from prep minutes');
select throws_ok($$ select transition_order('45000000-0000-0000-0000-000000000001', 'cancelled') $$, '22023', null, 'customer cannot cancel after accept');
select is(transition_order('45000000-0000-0000-0000-000000000001', 'accepted') ->> 'changed', 'false', 'same status is a no-op');
select lives_ok($$ select transition_order('45000000-0000-0000-0000-000000000001', 'ready') $$, 'ready');
select throws_ok($$ select transition_order('45000000-0000-0000-0000-000000000001', 'out_for_delivery') $$, '22023', null, 'pickup orders do not go out for delivery');
select lives_ok($$ select transition_order('45000000-0000-0000-0000-000000000001', 'picked_up') $$, 'picked up');
select is((select array[available, pending, reserved] from loyalty_balances where account_id = '65000000-0000-0000-0000-000000000001'),
  array[900, 0, 0], 'points confirmed (+200) and reward captured (−300)');
select is((select count(*)::int from order_events where order_id = '45000000-0000-0000-0000-000000000001'), 3, 'each change logged');
select ok((select count(*) from notifications_outbox where payload ->> 'order_id' = '45000000-0000-0000-0000-000000000001' and template = 'order_picked_up') = 1, 'customer notified');

-- Store rejects → refund queued; refund completes → refunded.
select lives_ok($$ select transition_order('45000000-0000-0000-0000-000000000002', 'rejected', 'a5000000-0000-0000-0000-000000000002', 'staff', 'Out of dough') $$, 'reject');
select is((select amount_cents from refunds where order_id = '45000000-0000-0000-0000-000000000002'), 1800, 'full refund queued');
select lives_ok($$ select complete_refund((select id from refunds where order_id = '45000000-0000-0000-0000-000000000002'), 're_test') $$, 'refund completes');
select is((select array[status::text, payment_status::text] from orders where id = '45000000-0000-0000-0000-000000000002'),
  array['refunded', 'refunded'], 'order and payment refunded');

-- Curbside / pickup arrival and auto-cancel.
select ok(mark_arrived('45000000-0000-0000-0000-000000000003', 'a5000000-0000-0000-0000-000000000001', '3'), 'customer arrived');
update orders set created_at = now() - interval '20 minutes' where id = '45000000-0000-0000-0000-000000000003';
select is(auto_cancel_stale_orders(), 1, 'stale order auto-cancelled');
select is((select status::text from orders where id = '45000000-0000-0000-0000-000000000003'), 'cancelled_by_store', 'status is cancelled_by_store');

select * from finish();
rollback;
