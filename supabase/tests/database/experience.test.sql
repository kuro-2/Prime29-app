-- PCD experience: reservations, RSVPs, invites, memberships, member profiles.
begin;
create extension if not exists pgtap with schema extensions;
set search_path = public, extensions;

select plan(24);

insert into auth.users (id, email, email_confirmed_at) values
  ('e0000000-0000-0000-0000-000000000001', 'guest@example.test', now()),
  ('e0000000-0000-0000-0000-000000000002', 'other@example.test', now()),
  ('e0000000-0000-0000-0000-000000000003', 'unverified@example.test', null);
insert into membership_invites (code, email, tier) values
  ('INVITE1', 'guest@example.test', 'diamond'),
  ('INVITE3', 'unverified@example.test', 'cut'),
  ('EXPIRED', null, 'cut');
update membership_invites set expires_at = now() - interval '1 day' where code = 'EXPIRED';

-- ---------------------------------------------------------------- reservations
set local role authenticated;
set local request.jwt.claims = '{"sub": "e0000000-0000-0000-0000-000000000001", "role": "authenticated"}';

select lives_ok($$
  insert into reservations (id, user_id, venue_id, starts_at, party)
  values ('e1000000-0000-0000-0000-000000000001', 'e0000000-0000-0000-0000-000000000001',
          'nara', now() + interval '2 days', '4') $$,
  'a guest books a table for themselves');
select isnt((select confirmation from reservations where id = 'e1000000-0000-0000-0000-000000000001'),
            null, 'the booking gets a confirmation code');
select throws_ok($$
  insert into reservations (user_id, venue_id, starts_at, party)
  values ('e0000000-0000-0000-0000-000000000002', 'nara', now() + interval '2 days', '2') $$,
  '42501', null, 'cannot book for someone else');
select throws_ok($$
  insert into reservations (user_id, venue_id, starts_at, party)
  values ('e0000000-0000-0000-0000-000000000001', 'nara', now() - interval '2 days', '2') $$,
  '42501', null, 'cannot book in the past');
select throws_ok($$
  insert into reservations (user_id, venue_id, starts_at, party, table_card)
  values ('e0000000-0000-0000-0000-000000000001', 'nara', now() + interval '2 days', '2', true) $$,
  '42501', null, 'the table card is for members');
update reservations set party = '9' where id = 'e1000000-0000-0000-0000-000000000001';
select is((select party from reservations where id = 'e1000000-0000-0000-0000-000000000001'), '4',
          'bookings cannot be edited directly');

set local request.jwt.claims = '{"sub": "e0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*)::int from reservations), 0, 'others cannot see the booking');
select throws_ok($$ select cancel_reservation('e1000000-0000-0000-0000-000000000001') $$,
                 '22023', null, 'others cannot cancel it');

set local request.jwt.claims = '{"sub": "e0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select is((cancel_reservation('e1000000-0000-0000-0000-000000000001')).status, 'cancelled',
          'the guest cancels their booking');
select throws_ok($$ select cancel_reservation('e1000000-0000-0000-0000-000000000001') $$,
                 '22023', null, 'a cancelled booking stays cancelled');

-- ---------------------------------------------------------------- RSVPs
select lives_ok($$
  insert into event_rsvps (user_id, event_id) values
    ('e0000000-0000-0000-0000-000000000001', 'nara-nights') $$,
  'anyone signed in can RSVP to an open event');
select throws_ok($$
  insert into event_rsvps (user_id, event_id, members_only) values
    ('e0000000-0000-0000-0000-000000000001', 'socials-01', true) $$,
  '42501', null, 'members-only events need a membership');
select throws_ok($$
  insert into event_rsvps (user_id, event_id, members_only) values
    ('e0000000-0000-0000-0000-000000000001', 'socials-01', false) $$,
  '23514', null, 'Socials cannot be marked open');

-- ---------------------------------------------------------------- invites + memberships
select is((select count(*)::int from membership_invites), 0, 'guests cannot read invites');
select throws_ok($$ insert into memberships (user_id, tier) values
                    ('e0000000-0000-0000-0000-000000000001', 'diamond') $$,
                 '42501', null, 'guests cannot make themselves members');
select throws_ok($$ select redeem_membership_invite('NOPE') $$, '22023', null, 'unknown codes fail');
select throws_ok($$ select redeem_membership_invite('EXPIRED') $$, '22023', null, 'expired codes fail');

set local request.jwt.claims = '{"sub": "e0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select throws_ok($$ select redeem_membership_invite('INVITE1') $$, '22023', null,
                 'an invite only works for the email it was sent to');
set local request.jwt.claims = '{"sub": "e0000000-0000-0000-0000-000000000003", "role": "authenticated"}';
select throws_ok($$ select redeem_membership_invite('INVITE3') $$, '22023', null,
                 'the email must be verified');

set local request.jwt.claims = '{"sub": "e0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select is((redeem_membership_invite(' invite1 ')).tier, 'diamond', 'the invited guest activates');
select lives_ok($$
  insert into event_rsvps (user_id, event_id, members_only, bringing_guest) values
    ('e0000000-0000-0000-0000-000000000001', 'socials-01', true, true) $$,
  'members can RSVP to Socials');

-- ---------------------------------------------------------------- member profiles
select lives_ok($$ update member_profiles set details = '{"drink":"Old Fashioned"}', diet = '{Vegan}'
                    where user_id = 'e0000000-0000-0000-0000-000000000001' $$,
                'members edit their own profile');
set local request.jwt.claims = '{"sub": "e0000000-0000-0000-0000-000000000002", "role": "authenticated"}';
select is((select count(*)::int from member_profiles) + (select count(*)::int from memberships),
          0, 'others see no profiles or memberships');

set local request.jwt.claims = '{"sub": "e0000000-0000-0000-0000-000000000001", "role": "authenticated"}';
select is(jsonb_array_length(export_my_data() -> 'experience' -> 'event_rsvps'), 2,
          'the data export includes the experience');
reset role;

select * from finish();
rollback;
