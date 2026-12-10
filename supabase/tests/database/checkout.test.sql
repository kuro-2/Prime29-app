-- Checkout functions: atomic idempotent order creation, reward reservation,
-- paid/failed transitions, ledger accounting and grants.
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(16);

insert into auth.users (id, email) values ('a4000000-0000-0000-0000-000000000001', 'buyer@example.test');
insert into restaurants (id, name, slug, status) values
  ('14000000-0000-0000-0000-000000000001', 'Checkout Cafe', 'checkout-cafe', 'live');
insert into locations (id, restaurant_id, name, line1, city, state, zip, lat, lng) values
  ('24000000-0000-0000-0000-000000000001', '14000000-0000-0000-0000-000000000001', 'C1', '1 B St', 'Hoboken', 'NJ', '07030', 40.74, -74.03);
insert into loyalty_programs (id, restaurant_id) values
  ('54000000-0000-0000-0000-000000000001', '14000000-0000-0000-0000-000000000001');
insert into loyalty_accounts (id, program_id, user_id) values
  ('64000000-0000-0000-0000-000000000001', '54000000-0000-0000-0000-000000000001', 'a4000000-0000-0000-0000-000000000001');
insert into loyalty_ledger (account_id, type, points, status, reason) values
  ('64000000-0000-0000-0000-000000000001', 'bonus', 600, 'available', 'test');
insert into rewards (id, program_id, name, points_cost, type, value) values
  ('74000000-0000-0000-0000-000000000001', '54000000-0000-0000-0000-000000000001', '$5 off', 500, 'amount_off', 500);
insert into promotions (id, restaurant_id, name, type, value) values
  ('84000000-0000-0000-0000-000000000001', '14000000-0000-0000-0000-000000000001', '10% off', 'percent_off', 1000);

create temp table args as select jsonb_build_object(
  'order', jsonb_build_object(
    'user_id', 'a4000000-0000-0000-0000-000000000001',
    'restaurant_id', '14000000-0000-0000-0000-000000000001',
    'location_id', '24000000-0000-0000-0000-000000000001',
    'mode', 'pickup', 'subtotal_cents', 2000, 'discount_cents', 500,
    'delivery_fee_cents', 0, 'service_fee_cents', 100, 'other_fees_cents', 0,
    'tax_cents', 106, 'tip_cents', 0, 'total_cents', 1706,
    'reward_id', '74000000-0000-0000-0000-000000000001', 'reward_points', 500,
    'loyalty_account_id', '64000000-0000-0000-0000-000000000001',
    'promotion_id', '84000000-0000-0000-0000-000000000001',
    'points_earned', 150, 'idempotency_key', 'idem-1'),
  'items', jsonb_build_array(jsonb_build_object(
    'name_snapshot', 'Bagel', 'unit_price_cents', 1000, 'quantity', 2, 'line_total_cents', 2000))
) as p;

create temp table r1 as select place_order_tx(p) as res from args;
select is((select (res ->> 'existing')::boolean from r1), false, 'first call creates the order');
select is((select count(*)::int from order_items oi join r1 on oi.order_id = (r1.res ->> 'order_id')::uuid), 1, 'items inserted');
select is((select place_order_tx(p) ->> 'order_id' from args), (select res ->> 'order_id' from r1), 'same idempotency key returns the same order');
select is((select count(*)::int from orders where idempotency_key = 'idem-1'), 1, 'no duplicate order');
select is((select reserved from loyalty_balances where account_id = '64000000-0000-0000-0000-000000000001'), 500, 'reward points reserved');

-- Not enough points for a second reservation.
select throws_ok(
  $$ select place_order_tx(jsonb_set(jsonb_set(p, '{order,idempotency_key}', '"idem-2"'), '{order,reward_points}', '500')) from args $$,
  '22023', 'not enough points', 'over-redeeming is refused');

select ok((select mark_order_paid((res ->> 'order_id')::uuid, 'pi_test') from r1), 'pending order is marked paid');
select ok(not (select mark_order_paid((res ->> 'order_id')::uuid, 'pi_test') from r1), 'marking paid twice is a no-op');
select is((select status::text from orders o join r1 on o.id = (r1.res ->> 'order_id')::uuid), 'placed', 'status is placed');
select is((select pending from loyalty_balances where account_id = '64000000-0000-0000-0000-000000000001'), 150, 'points earned as pending');
select is((select count(*)::int from promotion_redemptions where promotion_id = '84000000-0000-0000-0000-000000000001'), 1, 'promotion redemption recorded');
select ok((select count(*) from notifications_outbox where payload ->> 'order_id' = (select res ->> 'order_id' from r1)) >= 2, 'receipt and push queued');
select ok(not (select mark_order_payment_failed((res ->> 'order_id')::uuid) from r1), 'a paid order cannot be failed');

-- Failed payment releases the reservation.
create temp table r3 as select place_order_tx(jsonb_set(jsonb_set(p, '{order,idempotency_key}', '"idem-3"'), '{order,reward_points}', '100')) as res from args;
select ok((select mark_order_payment_failed((res ->> 'order_id')::uuid, 'card_declined') from r3), 'payment failure recorded');
select is((select reserved from loyalty_balances where account_id = '64000000-0000-0000-0000-000000000001'), 500, 'failed order released its 100 reserved points');

set local role authenticated;
select throws_ok($$ select place_order_tx('{}'::jsonb) $$, '42501', null, 'clients cannot call place_order_tx');

select * from finish();
rollback;
