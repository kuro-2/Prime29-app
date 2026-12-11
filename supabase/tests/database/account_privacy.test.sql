-- P10: data export, deletion blockers, order anonymisation, cascade on delete.
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(14);

insert into auth.users (id, email, email_confirmed_at) values
  ('ac000000-0000-0000-0000-000000000001', 'leaver@example.test', now()),
  ('ac000000-0000-0000-0000-000000000002', 'soleowner@example.test', now()),
  ('ac000000-0000-0000-0000-000000000003', 'other@example.test', now());
update profiles set full_name = 'Lee Leaver', phone = '(201) 555-0199'
 where id = 'ac000000-0000-0000-0000-000000000001';
insert into addresses (user_id, label, line1, city, state, zip, lat, lng) values
  ('ac000000-0000-0000-0000-000000000001', 'Home', '9 Elm St', 'Hoboken', 'NJ', '07030', 40.74, -74.03);
insert into restaurants (id, name, slug, status) values
  ('1c000000-0000-0000-0000-000000000001', 'Privacy Pies', 'privacy-pies', 'live');
insert into locations (id, restaurant_id, name, line1, city, state, zip, lat, lng) values
  ('2c000000-0000-0000-0000-000000000001', '1c000000-0000-0000-0000-000000000001', 'L1', '1 A St',
   'Hoboken', 'NJ', '07030', 40.74, -74.03);
insert into restaurant_members (restaurant_id, user_id, role) values
  ('1c000000-0000-0000-0000-000000000001', 'ac000000-0000-0000-0000-000000000002', 'owner');
insert into orders (id, user_id, restaurant_id, location_id, mode, status, payment_status,
                    subtotal_cents, total_cents, idempotency_key, customer_snapshot,
                    address_snapshot, instructions)
values
  ('4c000000-0000-0000-0000-000000000001', 'ac000000-0000-0000-0000-000000000001',
   '1c000000-0000-0000-0000-000000000001', '2c000000-0000-0000-0000-000000000001',
   'delivery', 'delivered', 'succeeded', 2000, 2000, 'k16-1',
   '{"name":"Lee Leaver","phone":"(201) 555-0199"}',
   '{"line1":"9 Elm St","city":"Hoboken","state":"NJ","zip":"07030"}', 'Ring twice'),
  ('4c000000-0000-0000-0000-000000000002', 'ac000000-0000-0000-0000-000000000001',
   '1c000000-0000-0000-0000-000000000001', '2c000000-0000-0000-0000-000000000001',
   'pickup', 'preparing', 'succeeded', 1000, 1000, 'k16-2', '{"name":"Lee Leaver"}', null, null);

-- ---------------------------------------------------------------- export
set local role authenticated;
set local request.jwt.claims = '{"sub": "ac000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select is((export_my_data() -> 'profile' ->> 'full_name'), 'Lee Leaver', 'export has the profile');
select is(jsonb_array_length(export_my_data() -> 'orders'), 2, 'export has every order');
select is(jsonb_array_length(export_my_data() -> 'addresses'), 1, 'export has addresses');
select is((export_my_data() -> 'account' ->> 'email'), 'leaver@example.test', 'export has the email');

-- ---------------------------------------------------------------- blockers
select is(account_deletion_blockers(), '{active_order}'::text[], 'an order in progress blocks deletion');
reset role;
update orders set status = 'picked_up' where id = '4c000000-0000-0000-0000-000000000002';
set local role authenticated;
set local request.jwt.claims = '{"sub": "ac000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select is(account_deletion_blockers(), '{}'::text[], 'no blockers once orders are done');
set local request.jwt.claims = '{"sub": "ac000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is(account_deletion_blockers(), '{sole_owner}'::text[], 'a sole owner must hand over first');
select throws_ok($$ select anonymize_user_orders('ac000000-0000-0000-0000-000000000001') $$,
                 '42501', null, 'customers cannot call the anonymiser');
reset role;

set local role anon;
select throws_ok($$ select export_my_data() $$, '42501', null, 'anon cannot export');
reset role;

-- ---------------------------------------------------------------- anonymise + delete
set local role service_role;
select is(anonymize_user_orders('ac000000-0000-0000-0000-000000000001'), 2, 'both orders anonymised');
reset role;
select is((select customer_snapshot ->> 'name' from orders where id = '4c000000-0000-0000-0000-000000000001'),
          'Deleted guest', 'name removed from the order');
select is((select address_snapshot from orders where id = '4c000000-0000-0000-0000-000000000001'),
          '{"zip":"07030","city":"Hoboken","state":"NJ"}'::jsonb,
          'street address removed, city/state/zip kept for tax records');

delete from auth.users where id = 'ac000000-0000-0000-0000-000000000001';
select is((select count(*)::int from profiles where id = 'ac000000-0000-0000-0000-000000000001')
            + (select count(*)::int from addresses where user_id = 'ac000000-0000-0000-0000-000000000001'),
          0, 'profile and addresses are gone');
select is((select count(*)::int from orders where id in ('4c000000-0000-0000-0000-000000000001',
                                                         '4c000000-0000-0000-0000-000000000002') and user_id is null),
          2, 'orders stay for the restaurant, unlinked');

select * from finish();
rollback;
