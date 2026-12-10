-- P8 loyalty: refunds/partial refunds/cancel, tiers up & down (grace),
-- expiry (inactivity, rolling, birthday), referral abuse, adjust,
-- velocity flag, templates.
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(43);

insert into auth.users (id, email) values
  ('a9000000-0000-0000-0000-000000000001', 'owner9@example.test'),
  ('a9000000-0000-0000-0000-000000000002', 'eater9@example.test'),
  ('a9000000-0000-0000-0000-000000000003', 'friend9@example.test'),
  ('a9000000-0000-0000-0000-000000000004', 'sneaky9@example.test');
insert into restaurants (id, name, slug, status) values
  ('19000000-0000-0000-0000-000000000001', 'Loyal Pies', 'loyal-pies', 'live');
insert into locations (id, restaurant_id, name, line1, city, state, zip, lat, lng) values
  ('29000000-0000-0000-0000-000000000001', '19000000-0000-0000-0000-000000000001', 'L1', '1 A St', 'Hoboken', 'NJ', '07030', 40.74, -74.03);
insert into restaurant_members (restaurant_id, user_id, role) values
  ('19000000-0000-0000-0000-000000000001', 'a9000000-0000-0000-0000-000000000001', 'owner');

-- Template (as the owner).
set local role authenticated;
set local request.jwt.claims = '{"sub": "a9000000-0000-0000-0000-000000000001", "role": "authenticated"}';
create temp table prog as select apply_loyalty_template('19000000-0000-0000-0000-000000000001', 'classic') as id;
reset role;
select is((select count(*)::int from loyalty_tiers where program_id = (select id from prog)), 3, 'template makes 3 tiers');
select is((select count(*)::int from rewards where program_id = (select id from prog)), 3, 'and 3 rewards');
update loyalty_programs set referral_min_order_cents = 1500, first_order_bonus = 100 where id = (select id from prog);

insert into loyalty_accounts (id, program_id, user_id) values
  ('39000000-0000-0000-0000-000000000002', (select id from prog), 'a9000000-0000-0000-0000-000000000002');
select is((select t.name from loyalty_accounts a join loyalty_tiers t on t.id = a.tier_id
            where a.id = '39000000-0000-0000-0000-000000000002'), 'Member', 'new members start as Member');

-- Order helper.
create or replace function pg_temp.order_for(p_id uuid, p_user uuid, p_acct uuid, p_points int, p_total int, p_fp text default null)
returns void language plpgsql as $f$
begin
  insert into orders (id, user_id, restaurant_id, location_id, mode, status, payment_status, subtotal_cents,
                      total_cents, idempotency_key, loyalty_account_id, points_earned, card_fingerprint)
  values (p_id, p_user, '19000000-0000-0000-0000-000000000001', '29000000-0000-0000-0000-000000000001',
          'pickup', 'placed', 'succeeded', p_total, p_total, p_id::text, p_acct, p_points, p_fp);
  insert into loyalty_ledger (account_id, order_id, type, points, status, reason)
  values (p_acct, p_id, 'earn_pending', p_points, 'pending', 'test');
end $f$;
create or replace function pg_temp.bal(p_acct uuid) returns int[] language sql as $f$
  select array[available - reserved, pending] from loyalty_balances where account_id = p_acct $f$;

-- Partial refund before completion reduces pending; completion confirms the rest.
select pg_temp.order_for('49000000-0000-0000-0000-000000000001', 'a9000000-0000-0000-0000-000000000002',
                         '39000000-0000-0000-0000-000000000002', 200, 2000);
update orders set refunded_cents = 500 where id = '49000000-0000-0000-0000-000000000001';
select is(pg_temp.bal('39000000-0000-0000-0000-000000000002'), array[0, 150], '25% refund voids 50 pending points');
select is((select array[points_earned, points_reversed] from orders where id = '49000000-0000-0000-0000-000000000001'),
  array[150, 50], 'order keeps net points');
select is(apply_pos_status('49000000-0000-0000-0000-000000000001', 'picked_up')::text, 'picked_up', 'completed');
select is(pg_temp.bal('39000000-0000-0000-0000-000000000002'), array[250, 0], '150 confirmed + 100 first-order bonus');

-- Partial refund after completion reverses available points; full refund the rest.
update orders set refunded_cents = 1000 where id = '49000000-0000-0000-0000-000000000001';
select is(pg_temp.bal('39000000-0000-0000-0000-000000000002'), array[200, 0], 'refund to 50% takes back 50 more');
update orders set refunded_cents = 2000 where id = '49000000-0000-0000-0000-000000000001';
select is(pg_temp.bal('39000000-0000-0000-0000-000000000002'), array[100, 0], 'full refund reverses all order points (bonus stays)');
update orders set refunded_cents = 2000 where id = '49000000-0000-0000-0000-000000000001';
select is(pg_temp.bal('39000000-0000-0000-0000-000000000002'), array[100, 0], 'repeat refund events are idempotent');

-- Cancellation voids pending.
select pg_temp.order_for('49000000-0000-0000-0000-000000000002', 'a9000000-0000-0000-0000-000000000002',
                         '39000000-0000-0000-0000-000000000002', 300, 3000);
select lives_ok($$ select transition_order('49000000-0000-0000-0000-000000000002', 'rejected', null, 'staff', 'closed') $$, 'store rejects');
select is(pg_temp.bal('39000000-0000-0000-0000-000000000002'), array[100, 0], 'cancelled order earns nothing');
update orders set refunded_cents = 3000 where id = '49000000-0000-0000-0000-000000000002';
select is(pg_temp.bal('39000000-0000-0000-0000-000000000002'), array[100, 0], 'refund after cancel doesn''t double-void');

-- Tier up immediately.
insert into loyalty_ledger (account_id, type, points, status, reason) values
  ('39000000-0000-0000-0000-000000000002', 'bonus', 1500, 'available', 'Double points weekend');
select is((select t.name from loyalty_accounts a join loyalty_tiers t on t.id = a.tier_id
            where a.id = '39000000-0000-0000-0000-000000000002'), 'Silver', 'upgrade is immediate');
select is((select count(*)::int from notifications_outbox where template = 'loyalty_tier_up'), 1, 'tier-up notice');

-- Tier down only after grace.
update loyalty_tiers set threshold_points = 5000 where program_id = (select id from prog) and name = 'Silver';
update loyalty_tiers set threshold_points = 9000 where program_id = (select id from prog) and name = 'Gold';
select loyalty_evaluate_tier('39000000-0000-0000-0000-000000000002');
select is((select t.name from loyalty_accounts a join loyalty_tiers t on t.id = a.tier_id
            where a.id = '39000000-0000-0000-0000-000000000002'), 'Silver', 'no downgrade outside the monthly run');
select loyalty_monthly();
select ok((select tier_grace_until > now() + interval '29 days' from loyalty_accounts
            where id = '39000000-0000-0000-0000-000000000002'), 'monthly run starts 30-day grace');
select is((select count(*)::int from notifications_outbox where template = 'loyalty_tier_grace'), 2, 'grace notice by push + email');
update loyalty_accounts set tier_grace_until = now() - interval '1 minute' where id = '39000000-0000-0000-0000-000000000002';
select loyalty_monthly();
select is((select t.name from loyalty_accounts a join loyalty_tiers t on t.id = a.tier_id
            where a.id = '39000000-0000-0000-0000-000000000002'), 'Member', 'downgrade after grace');

-- Referrals: abuse checks.
create temp table codes as select referral_code as code from loyalty_accounts where id = '39000000-0000-0000-0000-000000000002';
grant select on codes to authenticated;
set local role authenticated;
set local request.jwt.claims = '{"sub": "a9000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select throws_ok(format('select apply_referral_code(%L, %L)', (select id from prog), (select code from codes)),
  '22023', 'You can''t use your own code.', 'no self-referral');
reset role;
insert into devices (user_id, fcm_token, platform, app) values ('a9000000-0000-0000-0000-000000000002', 'tok-shared', 'ios', 'customer');
update devices set user_id = 'a9000000-0000-0000-0000-000000000004' where fcm_token = 'tok-shared';
set local role authenticated;
set local request.jwt.claims = '{"sub": "a9000000-0000-0000-0000-000000000004", "role": "authenticated"}';
select throws_ok(format('select apply_referral_code(%L, %L)', (select id from prog), (select code from codes)),
  '22023', 'This code can''t be used on this device.', 'same device blocked');
select throws_ok(format('select apply_referral_code(%L, %L)', (select id from prog), 'NOPE1234'),
  '22023', null, 'unknown code');
set local request.jwt.claims = '{"sub": "a9000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select is(apply_referral_code((select id from prog), lower((select code from codes))), 'pending', 'friend applies code (any case)');
select throws_ok(format('select apply_referral_code(%L, %L)', (select id from prog), (select code from codes)),
  '22023', 'You''ve already used a referral code here.', 'only one code');
reset role;

-- Friend's first order below the minimum: still pending; qualifying order pays both.
create temp table friend as select id from loyalty_accounts where user_id = 'a9000000-0000-0000-0000-000000000003';
select pg_temp.order_for('49000000-0000-0000-0000-000000000003', 'a9000000-0000-0000-0000-000000000003',
                         (select id from friend), 50, 1000, 'fp-friend');
select apply_pos_status('49000000-0000-0000-0000-000000000003', 'picked_up');
select is((select status from referral_claims), 'pending', 'small first order doesn''t qualify');
select pg_temp.order_for('49000000-0000-0000-0000-000000000004', 'a9000000-0000-0000-0000-000000000003',
                         (select id from friend), 200, 2000, 'fp-friend');
select apply_pos_status('49000000-0000-0000-0000-000000000004', 'picked_up');
select is((select status from referral_claims), 'rewarded', 'qualifying order pays the referral');
select is((select count(*)::int from loyalty_ledger where type = 'referral'), 2, 'both sides get points');

-- Same card as the referrer → rejected.
insert into loyalty_accounts (id, program_id, user_id) values
  ('39000000-0000-0000-0000-000000000004', (select id from prog), 'a9000000-0000-0000-0000-000000000004');
insert into referral_claims (program_id, referrer_account_id, referee_account_id) values
  ((select id from prog), '39000000-0000-0000-0000-000000000002', '39000000-0000-0000-0000-000000000004');
update orders set card_fingerprint = 'fp-owner' where id = '49000000-0000-0000-0000-000000000001';
select pg_temp.order_for('49000000-0000-0000-0000-000000000005', 'a9000000-0000-0000-0000-000000000004',
                         '39000000-0000-0000-0000-000000000004', 200, 2000, 'fp-owner');
select apply_pos_status('49000000-0000-0000-0000-000000000005', 'picked_up');
select is((select status from referral_claims where referee_account_id = '39000000-0000-0000-0000-000000000004'),
  'rejected', 'referrer''s own card can''t earn a referral');

-- Manual adjust: managers only, reason required, never below zero.
set local role authenticated;
set local request.jwt.claims = '{"sub": "a9000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select throws_ok($$ select loyalty_adjust('39000000-0000-0000-0000-000000000002', 50, 'gift') $$, '42501', null, 'customers can''t adjust');
select throws_ok($$ insert into loyalty_ledger (account_id, type, points, status) values ('39000000-0000-0000-0000-000000000002', 'bonus', 5, 'available') $$,
  '42501', null, 'no direct ledger writes');
set local request.jwt.claims = '{"sub": "a9000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select throws_ok($$ select loyalty_adjust('39000000-0000-0000-0000-000000000002', 50, ' ') $$, '22023', null, 'reason required');
select throws_ok($$ select loyalty_adjust('39000000-0000-0000-0000-000000000002', -99999, 'oops') $$, '22023', null, 'can''t go below zero');
select is(loyalty_adjust('39000000-0000-0000-0000-000000000002', 50, 'Cold pizza'), 1900, 'manager adds 50 (1,600 + 250 referral + 50)');
select is((select (loyalty_liability('19000000-0000-0000-0000-000000000001') ->> 'members')::int), 3, 'liability report');
select is((select count(*)::int from loyalty_members('19000000-0000-0000-0000-000000000001', 'friend9')), 1, 'member search by email');
reset role;
select is((select count(*)::int from audit_log where action = 'loyalty.adjust'), 1, 'adjust is audited');

-- Velocity: the 4th reward in 24 h flags the account.
insert into loyalty_ledger (account_id, type, points, status, reason)
select '39000000-0000-0000-0000-000000000002', 'redeem_reserve', -10, 'reserved', 'r' from generate_series(1, 4);
select ok((select flagged_at is not null from loyalty_accounts where id = '39000000-0000-0000-0000-000000000002'), 'velocity flag');

-- Expiry: inactivity.
update loyalty_accounts set last_activity_at = now() - interval '13 months' where id = '39000000-0000-0000-0000-000000000004';
select loyalty_daily();
select is(pg_temp.bal('39000000-0000-0000-0000-000000000004'), array[0, 0], 'inactive points expire');

-- Expiry: rolling FIFO (old 300, spent 100 → 200 expire; new 50 stays).
update loyalty_programs set expiry_policy = 'rolling' where id = (select id from prog);
insert into loyalty_accounts (id, program_id, user_id) values
  ('39000000-0000-0000-0000-000000000009', (select id from prog), 'a9000000-0000-0000-0000-000000000001');
alter table loyalty_ledger disable trigger loyalty_ledger_no_update;
insert into loyalty_ledger (account_id, type, points, status, reason, created_at) values
  ('39000000-0000-0000-0000-000000000009', 'bonus', 300, 'available', 'old', now() - interval '13 months'),
  ('39000000-0000-0000-0000-000000000009', 'adjust', -100, 'available', 'spent', now() - interval '6 months'),
  ('39000000-0000-0000-0000-000000000009', 'bonus', 50, 'available', 'new', now() - interval '1 month');
alter table loyalty_ledger enable trigger loyalty_ledger_no_update;
select loyalty_daily();
select is(pg_temp.bal('39000000-0000-0000-0000-000000000009'), array[50, 0], 'oldest batch expires first');
select loyalty_daily();
select is(pg_temp.bal('39000000-0000-0000-0000-000000000009'), array[50, 0], 'expiry runs are idempotent');

-- Birthday: needs 30 days on file.
update loyalty_programs set birthday_reward_id = (select id from rewards where program_id = (select id from prog) and name = '$5 off')
 where id = (select id from prog);
insert into profiles (id, birthday) values ('a9000000-0000-0000-0000-000000000003', (now() at time zone 'America/New_York')::date - interval '30 years')
  on conflict (id) do update set birthday = excluded.birthday;
select loyalty_daily();
select is((select count(*)::int from loyalty_ledger where type = 'birthday'), 0, 'birthday set today doesn''t qualify');
update profiles set birthday_set_at = now() - interval '31 days' where id = 'a9000000-0000-0000-0000-000000000003';
select loyalty_daily();
select is((select points from loyalty_ledger where type = 'birthday'), 500, 'birthday gift = reward cost');
select loyalty_daily();
select is((select count(*)::int from loyalty_ledger where type = 'birthday'), 1, 'once a year');

select * from finish();
rollback;
