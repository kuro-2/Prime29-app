-- RLS tests for every policy in the P2 schema. Run: supabase test db
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(67);

-- ------------------------------------------------------------- fixtures
-- Users: owner, manager, staff (location A1 only), customers C & D, outsider X.
insert into auth.users (id, email, raw_user_meta_data) values
  ('00000000-0000-0000-0000-00000000000a', 'owner@test.local', '{"full_name":"Olivia Owner"}'),
  ('00000000-0000-0000-0000-00000000000b', 'manager@test.local', '{}'),
  ('00000000-0000-0000-0000-00000000000c', 'staff@test.local', '{}'),
  ('00000000-0000-0000-0000-0000000000c1', 'cust1@test.local', '{"name":"Carla"}'),
  ('00000000-0000-0000-0000-0000000000d1', 'cust2@test.local', '{}'),
  ('00000000-0000-0000-0000-0000000000ff', 'outsider@test.local', '{}');

insert into restaurants (id, name, slug, status) values
  ('10000000-0000-0000-0000-00000000000a', 'Live Pizza', 'live-pizza', 'live'),
  ('10000000-0000-0000-0000-00000000000b', 'Draft Tacos', 'draft-tacos', 'draft');

insert into locations (id, restaurant_id, name, line1, city, state, zip, lat, lng) values
  ('20000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-00000000000a', 'A1', '1 Main St', 'Hoboken', 'NJ', '07030', 40.744, -74.032),
  ('20000000-0000-0000-0000-0000000000a2', '10000000-0000-0000-0000-00000000000a', 'A2', '2 Main St', 'Hoboken', 'NJ', '07030', 40.745, -74.030),
  ('20000000-0000-0000-0000-0000000000b1', '10000000-0000-0000-0000-00000000000b', 'B1', '3 Main St', 'Hoboken', 'NJ', '07030', 40.746, -74.031);

insert into restaurant_members (restaurant_id, user_id, role, location_ids, pin_hash) values
  ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000a', 'owner', null, 'secret-hash'),
  ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000b', 'manager', null, null),
  ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-00000000000c', 'staff',
   array['20000000-0000-0000-0000-0000000000a1']::uuid[], null);

insert into opening_hours (location_id, weekday, opens, closes) values
  ('20000000-0000-0000-0000-0000000000a1', 1, '11:00', '22:00'),
  ('20000000-0000-0000-0000-0000000000b1', 1, '11:00', '22:00');

insert into menus (id, restaurant_id, name) values
  ('30000000-0000-0000-0000-00000000000a', '10000000-0000-0000-0000-00000000000a', 'All day'),
  ('30000000-0000-0000-0000-00000000000b', '10000000-0000-0000-0000-00000000000b', 'All day');
insert into categories (id, menu_id, name) values
  ('31000000-0000-0000-0000-00000000000a', '30000000-0000-0000-0000-00000000000a', 'Pizza');
insert into items (id, restaurant_id, category_id, name, base_price_cents) values
  ('32000000-0000-0000-0000-00000000000a', '10000000-0000-0000-0000-00000000000a', '31000000-0000-0000-0000-00000000000a', 'Pepperoni', 1499),
  ('32000000-0000-0000-0000-00000000000b', '10000000-0000-0000-0000-00000000000b', null, 'Taco', 399);
insert into modifier_groups (id, restaurant_id, name) values
  ('33000000-0000-0000-0000-00000000000a', '10000000-0000-0000-0000-00000000000a', 'Size');
insert into modifiers (id, group_id, name, price_cents) values
  ('34000000-0000-0000-0000-00000000000a', '33000000-0000-0000-0000-00000000000a', 'Large', 300);

insert into orders (id, user_id, restaurant_id, location_id, mode, status, idempotency_key, total_cents) values
  ('40000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000c1', '10000000-0000-0000-0000-00000000000a', '20000000-0000-0000-0000-0000000000a1', 'pickup', 'placed', 'k1', 1499),
  ('40000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000d1', '10000000-0000-0000-0000-00000000000a', '20000000-0000-0000-0000-0000000000a2', 'delivery', 'delivered', 'k2', 2000);
insert into order_items (order_id, name_snapshot, unit_price_cents, quantity, line_total_cents) values
  ('40000000-0000-0000-0000-0000000000c1', 'Pepperoni', 1499, 1, 1499),
  ('40000000-0000-0000-0000-0000000000d1', 'Pepperoni', 1499, 1, 1499);
insert into order_events (order_id, to_status) values
  ('40000000-0000-0000-0000-0000000000c1', 'placed'),
  ('40000000-0000-0000-0000-0000000000d1', 'delivered');

insert into promotions (id, restaurant_id, name, type, value, auto_apply, code) values
  ('50000000-0000-0000-0000-0000000000a1', '10000000-0000-0000-0000-00000000000a', 'Auto 10%', 'percent_off', 1000, true, null),
  ('50000000-0000-0000-0000-0000000000a2', '10000000-0000-0000-0000-00000000000a', 'Secret code', 'amount_off', 500, false, 'SECRET5');

insert into loyalty_programs (id, restaurant_id) values
  ('60000000-0000-0000-0000-00000000000a', '10000000-0000-0000-0000-00000000000a');
insert into loyalty_tiers (program_id, name, threshold_points) values
  ('60000000-0000-0000-0000-00000000000a', 'Member', 0);
insert into rewards (program_id, name, points_cost, type, value) values
  ('60000000-0000-0000-0000-00000000000a', '$5 off', 500, 'amount_off', 500);
insert into loyalty_accounts (id, program_id, user_id) values
  ('61000000-0000-0000-0000-0000000000c1', '60000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-0000000000c1');
insert into loyalty_ledger (account_id, type, points, status) values
  ('61000000-0000-0000-0000-0000000000c1', 'bonus', 100, 'available'),
  ('61000000-0000-0000-0000-0000000000c1', 'earn_pending', 150, 'pending');

insert into audit_log (restaurant_id, action, entity) values
  ('10000000-0000-0000-0000-00000000000a', 'price_change', 'items');

create function pg_temp.login(uid uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', json_build_object('sub', uid, 'role', 'authenticated')::text, true);
  perform set_config('role', 'authenticated', true);
end;
$$;
create function pg_temp.logout() returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claims', '', true);
  perform set_config('role', 'anon', true);
end;
$$;

-- ------------------------------------------------------------- triggers
select is((select full_name from profiles where id = '00000000-0000-0000-0000-0000000000c1'),
  'Carla', 'new auth user gets a profile');
select ok((select location is not null from locations where id = '20000000-0000-0000-0000-0000000000a1'),
  'location point is derived from lat/lng');
select ok((select short_code ~ '^[A-HJ-NP-Z2-9]{4}$' from orders where id = '40000000-0000-0000-0000-0000000000c1'),
  'orders get a readable short code');
select throws_ok($$ update loyalty_ledger set points = 999 $$, '42501', 'loyalty_ledger is append-only',
  'ledger rejects updates');
select throws_ok($$ delete from loyalty_ledger $$, '42501', 'loyalty_ledger is append-only',
  'ledger rejects deletes');

-- ------------------------------------------------------------- anon
select pg_temp.logout();
select is((select count(*)::int from restaurants where id::text like '10000000%'), 1, 'anon sees only live restaurants');
select is((select count(*)::int from locations where restaurant_id::text like '10000000%'), 2, 'anon sees locations of live restaurants');
select is((select count(*)::int from opening_hours where location_id::text like '20000000%'), 1, 'anon sees hours of live restaurants');
select is((select count(*)::int from menus where restaurant_id::text like '10000000%'), 1, 'anon sees menus of live restaurants');
select is((select count(*)::int from items where restaurant_id::text like '10000000%'), 1, 'anon sees items of live restaurants');
select is((select count(*)::int from modifiers where group_id::text like '33000000%'), 1, 'anon sees modifiers of live restaurants');
select is((select count(*)::int from promotions where restaurant_id::text like '10000000%'), 1, 'anon sees only auto-applied, code-less promos');
select is((select count(*)::int from rewards where program_id::text like '60000000%'), 1, 'anon sees rewards of live programs');
select is((select count(*)::int from orders), 0, 'anon sees no orders');
select is((select count(*)::int from loyalty_accounts), 0, 'anon sees no loyalty accounts');
select is((select count(*)::int from profiles), 0, 'anon sees no profiles');
select throws_ok($$ insert into restaurants (name, slug) values ('x', 'x') $$, '42501', null,
  'anon cannot create restaurants');

-- ------------------------------------------------------------- customer C
select pg_temp.login('00000000-0000-0000-0000-0000000000c1');
select is((select count(*)::int from profiles), 1, 'customer sees only own profile');
select lives_ok($$ update profiles set marketing_sms = true where id = '00000000-0000-0000-0000-0000000000c1' $$,
  'customer updates own profile');
update profiles set full_name = 'Hacked' where id = '00000000-0000-0000-0000-0000000000d1';
select is((select count(*)::int from orders), 1, 'customer sees only own orders');
select is((select count(*)::int from order_items), 1, 'customer sees only own order items');
select is((select count(*)::int from order_events), 1, 'customer sees only own order events');
select throws_ok($$ insert into orders (restaurant_id, location_id, mode, idempotency_key)
  values ('10000000-0000-0000-0000-00000000000a', '20000000-0000-0000-0000-0000000000a1', 'pickup', 'evil') $$,
  '42501', null, 'customer cannot insert orders');
update orders set total_cents = 1 where id = '40000000-0000-0000-0000-0000000000c1';
select lives_ok($$ insert into addresses (user_id, line1, city, state, zip)
  values ('00000000-0000-0000-0000-0000000000c1', '9 Elm St', 'Hoboken', 'NJ', '07030') $$,
  'customer saves own address');
select throws_ok($$ insert into addresses (user_id, line1, city, state, zip)
  values ('00000000-0000-0000-0000-0000000000d1', '9 Elm St', 'Hoboken', 'NJ', '07030') $$,
  '42501', null, 'customer cannot save an address for someone else');
select lives_ok($$ insert into devices (user_id, fcm_token, platform, app)
  values ('00000000-0000-0000-0000-0000000000c1', 'tok', 'ios', 'customer') $$, 'customer registers device');
select lives_ok($$ insert into carts (user_id, location_id)
  values ('00000000-0000-0000-0000-0000000000c1', '20000000-0000-0000-0000-0000000000a1') $$, 'customer saves cart');
select is((select count(*)::int from loyalty_accounts), 1, 'customer sees own loyalty account');
select is((select count(*)::int from loyalty_ledger), 2, 'customer sees own ledger');
select is((select available from loyalty_balances), 100, 'balance view: available points');
select is((select pending from loyalty_balances), 150, 'balance view: pending points');
select throws_ok($$ insert into loyalty_ledger (account_id, type, points, status)
  values ('61000000-0000-0000-0000-0000000000c1', 'bonus', 100000, 'available') $$,
  '42501', null, 'customer cannot write to the ledger');
select throws_ok($$ insert into ratings (order_id, user_id, location_id, food_stars)
  values ('40000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000c1',
          '20000000-0000-0000-0000-0000000000a1', 5) $$,
  '42501', null, 'customer cannot rate an unfinished order');
select lives_ok($$ insert into support_tickets (order_id, user_id, type, message)
  values ('40000000-0000-0000-0000-0000000000c1', '00000000-0000-0000-0000-0000000000c1', 'late', 'Where is it?') $$,
  'customer opens a ticket on own order');
select throws_ok($$ insert into support_tickets (order_id, user_id, type, message)
  values ('40000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000c1', 'late', 'x') $$,
  '42501', null, 'customer cannot open a ticket on another order');
select throws_ok($$ select set_item_sold_out('32000000-0000-0000-0000-00000000000a',
  '20000000-0000-0000-0000-0000000000a1', 'infinity') $$, '42501', null, 'customer cannot 86 items');
select is((select count(*)::int from audit_log), 0, 'customer cannot read audit log');

-- ------------------------------------------------------------- customer D
select pg_temp.login('00000000-0000-0000-0000-0000000000d1');
select lives_ok($$ insert into ratings (order_id, user_id, location_id, food_stars, comment)
  values ('40000000-0000-0000-0000-0000000000d1', '00000000-0000-0000-0000-0000000000d1',
          '20000000-0000-0000-0000-0000000000a2', 4, 'Great') $$, 'customer rates own delivered order');
select is((select full_name from profiles), null, 'other customer profile was not changed');
select is((select enroll_in_loyalty('60000000-0000-0000-0000-00000000000a')) is not null, true,
  'customer can enroll in a live program');
select is((select count(*)::int from loyalty_ledger), 0, 'customer D cannot see C ledger');

-- ------------------------------------------------------------- staff (A1 only)
select pg_temp.login('00000000-0000-0000-0000-00000000000c');
select is((select count(*)::int from orders), 1, 'staff sees orders of assigned location only');
select lives_ok($$ select set_item_sold_out('32000000-0000-0000-0000-00000000000a',
  '20000000-0000-0000-0000-0000000000a1', 'infinity') $$, 'staff 86es an item at own location');
select throws_ok($$ select set_item_sold_out('32000000-0000-0000-0000-00000000000a',
  '20000000-0000-0000-0000-0000000000a2', 'infinity') $$, '42501', null, 'staff cannot 86 at other locations');
select lives_ok($$ select set_location_busy('20000000-0000-0000-0000-0000000000a1', 'auto', null, 15) $$,
  'staff sets busy minutes');
update locations set default_prep_minutes = 99 where id = '20000000-0000-0000-0000-0000000000a1';
update items set base_price_cents = 1 where id = '32000000-0000-0000-0000-00000000000a';
select lives_ok($$ select set_modifier_sold_out('34000000-0000-0000-0000-00000000000a', now() + interval '1 day') $$,
  'staff 86es a modifier');
select is((select count(*)::int from audit_log), 0, 'staff cannot read audit log');
select is((select count(*)::int from restaurant_members), 1, 'staff sees only own membership');
select throws_ok($$ select pin_hash from restaurant_members $$, '42501', null, 'PIN hashes are not selectable');

-- ------------------------------------------------------------- manager
select pg_temp.login('00000000-0000-0000-0000-00000000000b');
select is((select default_prep_minutes from locations where id = '20000000-0000-0000-0000-0000000000a1'), 20,
  'staff could not edit location settings');
select is((select base_price_cents from items where id = '32000000-0000-0000-0000-00000000000a'), 1499,
  'staff could not edit prices');
select is((select count(*)::int from orders), 2, 'manager sees all restaurant orders');
select lives_ok($$ update items set base_price_cents = 1599 where id = '32000000-0000-0000-0000-00000000000a' $$,
  'manager edits menu');
select lives_ok($$ insert into promotions (restaurant_id, name, type, value, code)
  values ('10000000-0000-0000-0000-00000000000a', 'New', 'amount_off', 200, 'NEW2') $$, 'manager creates promo');
select is((select count(*)::int from promotions where restaurant_id::text like '10000000%'), 3, 'manager sees code promos');
select is((select count(*)::int from audit_log), 2, 'manager reads audit log (incl. the price change)');
select is((select count(*)::int from loyalty_accounts), 2, 'manager sees program accounts');
select lives_ok($$ update ratings set reply = 'Thanks!' where order_id = '40000000-0000-0000-0000-0000000000d1' $$,
  'manager replies to rating');
select throws_ok($$ update ratings set food_stars = 5 $$, '42501', null, 'manager cannot change stars');
select throws_ok($$ insert into restaurant_members (restaurant_id, user_id, role)
  values ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-0000000000ff', 'owner') $$,
  '42501', null, 'manager cannot add members');
select throws_ok($$ update restaurants set commission_bps = 0 $$, '42501', null,
  'commission is not client-editable');
select is((select count(*)::int from items where restaurant_id = '10000000-0000-0000-0000-00000000000b'), 0,
  'manager cannot see other restaurants drafts');

-- ------------------------------------------------------------- owner
select pg_temp.login('00000000-0000-0000-0000-00000000000a');
select lives_ok($$ insert into restaurant_members (restaurant_id, user_id, role)
  values ('10000000-0000-0000-0000-00000000000a', '00000000-0000-0000-0000-0000000000ff', 'staff') $$,
  'owner adds a member');
select lives_ok($$ update restaurants set description = 'Best in town' where id = '10000000-0000-0000-0000-00000000000a' $$,
  'owner edits restaurant profile');

-- ------------------------------------------------------------- outsider
select pg_temp.login('00000000-0000-0000-0000-0000000000ff');
update menus set name = 'pwned' where restaurant_id = '10000000-0000-0000-0000-00000000000b';
select pg_temp.logout();
reset role;
select is((select name from menus where id = '30000000-0000-0000-0000-00000000000b'), 'All day',
  'non-members cannot edit menus');
select is((select total_cents from orders where id = '40000000-0000-0000-0000-0000000000c1'), 1499,
  'customers cannot edit orders');
select is((select rating_count from locations where id = '20000000-0000-0000-0000-0000000000a2'), 1,
  'rating aggregate updated by trigger');

select * from finish();
rollback;
