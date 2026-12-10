-- Merchant RPCs: create restaurant + owner, slugs, checklist & review,
-- platform-admin approval, staff PIN, memberships.
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(16);

insert into auth.users (id, email, raw_app_meta_data) values
  ('a6000000-0000-0000-0000-000000000001', 'owner6@example.test', '{}'),
  ('a6000000-0000-0000-0000-000000000002', 'admin6@example.test', '{"platform_admin": true}'),
  ('a6000000-0000-0000-0000-000000000003', 'stranger6@example.test', '{}');

set local role authenticated;
set local request.jwt.claims = '{"sub": "a6000000-0000-0000-0000-000000000001", "role": "authenticated"}';

create temp table r as select create_restaurant('Luigi''s Slice House!', '{Pizza}') as id;
select is((select slug from restaurants where id = (select id from r)), 'luigis-slice-house', 'slug from name');
select is((select role::text from restaurant_members where restaurant_id = (select id from r)), 'owner', 'creator is owner');
create temp table r2 as select create_restaurant('Luigi''s Slice House') as id;
select is((select slug from restaurants where id = (select id from r2)), 'luigis-slice-house-2', 'slug made unique');
select is((select status::text from restaurants where id = (select id from r)), 'draft', 'starts as draft');
select throws_ok($$ select submit_for_review((select id from r)) $$, '22023', 'Finish the checklist first', 'needs checklist');

insert into locations (id, restaurant_id, name, line1, city, state, zip, lat, lng)
values ('26000000-0000-0000-0000-000000000001', (select id from r), 'Main', '1 D St', 'Hoboken', 'NJ', '07030', 40.74, -74.03);
insert into opening_hours (location_id, weekday, opens, closes) values ('26000000-0000-0000-0000-000000000001', 1, '11:00', '22:00');
insert into items (restaurant_id, name, base_price_cents) values ((select id from r), 'Slice', 399);
create temp table z as select upsert_radius_zone('26000000-0000-0000-0000-000000000001', 3, 299) as id;
select is((select fee_cents from delivery_zones where id = (select id from z)), 299, 'radius zone created');
select upsert_radius_zone('26000000-0000-0000-0000-000000000001', 4, 399, 0, 0, null, (select id from z));
select is((select fee_cents from delivery_zones where id = (select id from z)), 399, 'radius zone updated');
select is((go_live_checklist((select id from r)) ->> 'menu')::boolean, true, 'checklist sees the menu');
select is(submit_for_review((select id from r))::text, 'pending', 'submitted for review');

select lives_ok($$ select set_my_pin((select id from r), '4321') $$, 'owner sets PIN');
select throws_ok($$ select set_my_pin((select id from r), '12') $$, '22023', 'PIN must be 4 digits', 'PIN format checked');
select is((select role::text from check_pin((select id from r), '4321')), 'owner', 'PIN identifies the member');
select is((select count(*)::int from check_pin((select id from r), '0000')), 0, 'wrong PIN matches nobody');
select ok((select count(*) from my_memberships()) >= 2, 'memberships listed');

select throws_ok($$ select set_restaurant_status((select id from r), 'live') $$, '42501', null, 'owners cannot approve themselves');
set local request.jwt.claims = '{"sub": "a6000000-0000-0000-0000-000000000002", "role": "authenticated", "app_metadata": {"platform_admin": true}}';
select set_restaurant_status((select id from r), 'live');
reset role;
select is((select status::text from restaurants where id = (select id from r)), 'live', 'platform admin approves');

select * from finish();
rollback;
