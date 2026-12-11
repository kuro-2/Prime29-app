-- P9: customers, reviews, support, reports, staff & audit, platform admin.
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(54);

insert into auth.users (id, email, email_confirmed_at) values
  ('ab000000-0000-0000-0000-000000000001', 'owner10@example.test', now()),
  ('ab000000-0000-0000-0000-000000000002', 'manager10@example.test', now()),
  ('ab000000-0000-0000-0000-000000000003', 'staff10@example.test', now()),
  ('ab000000-0000-0000-0000-000000000004', 'guest10@example.test', now()),
  ('ab000000-0000-0000-0000-000000000005', 'invitee10@example.test', now()),
  ('ab000000-0000-0000-0000-000000000006', 'unverified10@example.test', null),
  ('ab000000-0000-0000-0000-000000000007', 'admin10@example.test', now());
update profiles set full_name = 'Gina Guest', phone = '(201) 555-0142', email = 'guest10@example.test'
 where id = 'ab000000-0000-0000-0000-000000000004';
update profiles set full_name = 'Olive Owner' where id = 'ab000000-0000-0000-0000-000000000001';
insert into restaurants (id, name, slug, status) values
  ('1b000000-0000-0000-0000-000000000001', 'Report Pies', 'report-pies', 'live');
insert into locations (id, restaurant_id, name, line1, city, state, zip, lat, lng) values
  ('2b000000-0000-0000-0000-000000000001', '1b000000-0000-0000-0000-000000000001', 'L1', '1 A St', 'Hoboken', 'NJ', '07030', 40.74, -74.03);
insert into restaurant_members (restaurant_id, user_id, role) values
  ('1b000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000001', 'owner'),
  ('1b000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000002', 'manager'),
  ('1b000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000003', 'staff');

-- Program + guest account (as owner).
set local role authenticated;
set local request.jwt.claims = '{"sub": "ab000000-0000-0000-0000-000000000001", "role": "authenticated"}';
create temp table prog as select apply_loyalty_template('1b000000-0000-0000-0000-000000000001', 'classic') as id;
reset role;
insert into loyalty_accounts (id, program_id, user_id) values
  ('3b000000-0000-0000-0000-000000000004', (select id from prog), 'ab000000-0000-0000-0000-000000000004');

-- Two orders today: one good (with loyalty), one cancelled.
insert into orders (id, user_id, restaurant_id, location_id, mode, status, payment_status, subtotal_cents,
                    tax_cents, tip_cents, total_cents, idempotency_key, loyalty_account_id, accepted_at, ready_at)
values
  ('4b000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000004',
   '1b000000-0000-0000-0000-000000000001', '2b000000-0000-0000-0000-000000000001',
   'pickup', 'picked_up', 'succeeded', 2000, 130, 300, 2430, 'k10-1',
   '3b000000-0000-0000-0000-000000000004', now() - interval '30 minutes', now() - interval '18 minutes'),
  ('4b000000-0000-0000-0000-000000000002', 'ab000000-0000-0000-0000-000000000004',
   '1b000000-0000-0000-0000-000000000001', '2b000000-0000-0000-0000-000000000001',
   'delivery', 'cancelled_by_store', 'refunded', 1500, 0, 0, 1500, 'k10-2', null, null, null);
insert into order_items (order_id, name_snapshot, unit_price_cents, quantity, line_total_cents) values
  ('4b000000-0000-0000-0000-000000000001', 'Pepperoni', 1000, 2, 2000);
grant select on prog to authenticated;

-- ---------------------------------------------------------------- CRM
set local role authenticated;
set local request.jwt.claims = '{"sub": "ab000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select array[orders_count, lifetime_cents::int] from restaurant_customers('1b000000-0000-0000-0000-000000000001')),
  array[1, 2430], 'manager sees guest: cancelled orders excluded');
select is((select count(*)::int from restaurant_customers('1b000000-0000-0000-0000-000000000001', '555 0142')), 1,
  'search by phone digits');
select is((select count(*)::int from restaurant_customers('1b000000-0000-0000-0000-000000000001', 'nobody')), 0,
  'search miss');
select is(jsonb_array_length(restaurant_customer('1b000000-0000-0000-0000-000000000001',
  'ab000000-0000-0000-0000-000000000004') -> 'orders'), 2, 'detail lists orders');
select lives_ok($$ insert into customer_notes (restaurant_id, user_id, note) values
  ('1b000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000004', 'Prefers extra napkins') $$,
  'manager adds a note');
set local request.jwt.claims = '{"sub": "ab000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select throws_ok($$ select * from restaurant_customers('1b000000-0000-0000-0000-000000000001') $$, '42501',
  null, 'staff cannot see contact details');
select throws_ok($$ insert into customer_notes (restaurant_id, user_id, note) values
  ('1b000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000004', 'x') $$, '42501',
  null, 'staff cannot add notes');
select is((select count(*)::int from customer_notes), 0, 'staff cannot read notes');
reset role;

-- ---------------------------------------------------------------- reviews
insert into ratings (order_id, user_id, location_id, food_stars, delivery_thumb, comment) values
  ('4b000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000004',
   '2b000000-0000-0000-0000-000000000001', 4, true, 'Great crust');
set local role authenticated;
set local request.jwt.claims = '{"sub": "ab000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select is((select first_name from restaurant_reviews('1b000000-0000-0000-0000-000000000001')), 'Gina',
  'staff reads reviews with first name only');
select is((select count(*)::int from restaurant_reviews('1b000000-0000-0000-0000-000000000001', null, array[1, 2])), 0,
  'star filter');
select is((review_summary('1b000000-0000-0000-0000-000000000001') ->> 'average')::numeric, 4.00, 'average');

-- ---------------------------------------------------------------- support
set local request.jwt.claims = '{"sub": "ab000000-0000-0000-0000-000000000004", "role": "authenticated"}';
select lives_ok($$ insert into support_tickets (id, order_id, user_id, type, message) values
  ('5b000000-0000-0000-0000-000000000001', '4b000000-0000-0000-0000-000000000001',
   'ab000000-0000-0000-0000-000000000004', 'missing_item', 'No garlic knots') $$, 'guest opens a ticket');
select throws_ok($$ insert into support_tickets (order_id, user_id, type, message, points_given) values
  ('4b000000-0000-0000-0000-000000000001', 'ab000000-0000-0000-0000-000000000004', 'other', 'x', 999) $$,
  '42501', null, 'guest cannot set merchant columns');
reset role;
select is((select restaurant_id from support_tickets where id = '5b000000-0000-0000-0000-000000000001'),
  '1b000000-0000-0000-0000-000000000001'::uuid, 'ticket follows the order''s restaurant');
insert into refunds (order_id, amount_cents, reason) values ('4b000000-0000-0000-0000-000000000001', 400, 'knots');

set local role authenticated;
set local request.jwt.claims = '{"sub": "ab000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select throws_ok($$ update support_tickets set status = 'closed' $$, '42501', null, 'no direct ticket updates');
select is((select count(*)::int from restaurant_tickets('1b000000-0000-0000-0000-000000000001', 'open')), 1,
  'open tickets listed');
select throws_ok($$ select resolve_ticket('5b000000-0000-0000-0000-000000000001', ' ') $$, '22023', null,
  'reply required');
select lives_ok($$ select resolve_ticket('5b000000-0000-0000-0000-000000000001',
  'So sorry. We refunded the knots and added points.', 50) $$, 'manager resolves with points');
select lives_ok($$ select escalate_ticket('5b000000-0000-0000-0000-000000000001', 'Guest still unhappy') $$,
  'manager escalates');
set local request.jwt.claims = '{"sub": "ab000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select throws_ok($$ select resolve_ticket('5b000000-0000-0000-0000-000000000001', 'hi') $$, '42501', null,
  'staff cannot resolve');
reset role;
select is((select array[refund_cents, points_given] from support_tickets where id = '5b000000-0000-0000-0000-000000000001'),
  array[400, 50], 'ticket records the real refund and points');
select is((select count(*)::int from notifications_outbox where template = 'support_reply'), 2, 'guest told by push + email');
select is((select sum(points)::int from loyalty_ledger where account_id = '3b000000-0000-0000-0000-000000000004'
            and type = 'adjust'), 50, 'points posted to the ledger');

-- ---------------------------------------------------------------- reports
set local role authenticated;
set local request.jwt.claims = '{"sub": "ab000000-0000-0000-0000-000000000002", "role": "authenticated"}';
create temp table dash as select report_dashboard('1b000000-0000-0000-0000-000000000001', null,
  (now() at time zone 'America/New_York')::date - 6, (now() at time zone 'America/New_York')::date) as d;
select is((select (d -> 'current' ->> 'orders')::int from dash), 1, 'one good order');
select is((select array[(d -> 'current' ->> 'cancelled')::int, (d -> 'current' ->> 'placed')::int] from dash),
  array[1, 2], 'cancellation counts');
select is((select (d -> 'current' ->> 'sales_cents')::int from dash), 2000, 'sales = food subtotal');
select is((select (d -> 'current' ->> 'avg_prep_minutes')::numeric from dash), 12.0, 'avg prep from accepted→ready');
select is((select (d -> 'current' ->> 'loyalty_orders')::int from dash), 1, 'loyalty share');
select is((select (d -> 'current' ->> 'new_customers')::int from dash), 1, 'first-time guest counted as new');
select is((select jsonb_array_length(d -> 'by_hour') from dash), 24, '24 hourly buckets');
select is((select jsonb_array_length(d -> 'by_day') from dash), 7, 'one bucket per day');
select is((select d -> 'top_items' -> 0 ->> 'name' from dash), 'Pepperoni', 'top item');
select is((select (d -> 'previous' ->> 'orders')::int from dash), 0, 'previous period for deltas');
select throws_ok($$ select report_dashboard('1b000000-0000-0000-0000-000000000001', null, '2024-01-01', '2026-01-01') $$,
  '22023', null, 'range capped at a year');
select is((select count(*)::int from report_orders('1b000000-0000-0000-0000-000000000001', null,
  current_date - 7, current_date + 1)), 2, 'CSV rows include cancelled orders');
set local request.jwt.claims = '{"sub": "ab000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select throws_ok($$ select report_dashboard('1b000000-0000-0000-0000-000000000001', null, current_date, current_date) $$,
  '42501', null, 'staff cannot see reports');

-- ---------------------------------------------------------------- staff
set local request.jwt.claims = '{"sub": "ab000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select throws_ok($$ select invite_staff('1b000000-0000-0000-0000-000000000001', 'x@example.test', 'manager') $$,
  '42501', null, 'managers invite staff only');
select lives_ok($$ select invite_staff('1b000000-0000-0000-0000-000000000001', 'Invitee10@Example.test', 'staff') $$,
  'manager invites staff');
select throws_ok($$ select invite_staff('1b000000-0000-0000-0000-000000000001', 'staff10@example.test', 'staff') $$,
  '23505', null, 'existing members can''t be invited');
set local request.jwt.claims = '{"sub": "ab000000-0000-0000-0000-000000000006", "role": "authenticated"}';
select is(accept_staff_invites(), 0, 'unverified emails join nothing');
set local request.jwt.claims = '{"sub": "ab000000-0000-0000-0000-000000000005", "role": "authenticated"}';
select is(accept_staff_invites(), 1, 'invitee joins on sign-in');
set local request.jwt.claims = '{"sub": "ab000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*)::int from list_staff('1b000000-0000-0000-0000-000000000001')), 4, 'team of four');
select lives_ok($$ select set_member_pin((select id from restaurant_members where user_id = 'ab000000-0000-0000-0000-000000000005'), '4821') $$,
  'manager sets a staff PIN');
select throws_ok($$ select set_member_pin((select id from restaurant_members where user_id = 'ab000000-0000-0000-0000-000000000001'), '4821') $$,
  '42501', null, 'but not an owner''s');
select throws_ok($$ select update_member((select id from restaurant_members where user_id = 'ab000000-0000-0000-0000-000000000003'), 'staff', null, false) $$,
  '42501', null, 'only owners change the team');
set local request.jwt.claims = '{"sub": "ab000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select throws_ok($$ select update_member((select id from restaurant_members where user_id = 'ab000000-0000-0000-0000-000000000001'), 'manager', null, true) $$,
  '22023', null, 'owners can''t demote themselves');
select lives_ok($$ select update_member((select id from restaurant_members where user_id = 'ab000000-0000-0000-0000-000000000003'), 'staff', null, false) $$,
  'owner deactivates staff');

-- Price changes land in the audit log.
reset role;
insert into items (id, restaurant_id, name, base_price_cents) values
  ('6b000000-0000-0000-0000-000000000001', '1b000000-0000-0000-0000-000000000001', 'Garlic knots', 599);
set local role authenticated;
set local request.jwt.claims = '{"sub": "ab000000-0000-0000-0000-000000000001", "role": "authenticated"}';
update items set base_price_cents = 649 where id = '6b000000-0000-0000-0000-000000000001';
select is((select after ->> 'price_cents' from audit_feed('1b000000-0000-0000-0000-000000000001', null, 50, 'price.')),
  '649', 'price change audited');

-- ---------------------------------------------------------------- admin
select throws_ok($$ select * from admin_restaurants() $$, '42501', null, 'owners are not platform admins');
update feature_flags set enabled = false where key = 'referrals';
reset role;
select is((select enabled from feature_flags where key = 'referrals'), true, 'non-admins can''t flip flags');
set local role authenticated;
set local request.jwt.claims = '{"sub": "ab000000-0000-0000-0000-000000000007", "role": "authenticated", "app_metadata": {"platform_admin": true}}';
select is((select status::text from admin_restaurants(null, 'report-pies')), 'live', 'admin sees restaurants');
select lives_ok($$ select admin_set_commission('1b000000-0000-0000-0000-000000000001', 800) $$, 'admin sets commission');
select is((select count(*)::int from admin_tickets()), 0, 'resolved escalations hidden by default');
select is((select count(*)::int from admin_orders('report pies')), 2, 'admin searches orders by restaurant');

select * from finish();
rollback;
