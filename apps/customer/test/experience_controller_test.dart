import 'package:customer/app/providers.dart';
import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show User;

import 'helpers.dart';

class MockExperienceRepository extends Mock implements ExperienceRepository;

const _user = User(
  id: 'u1',
  appMetadata: {},
  userMetadata: {},
  aud: 'authenticated',
  createdAt: '2026-12-01T00:00:00Z',
);

final _at = DateTime(2030, 7, 4, 19, 30);

Future<(ProviderContainer, MockExperienceRepository)> _container({
  required bool signedIn,
}) async {
  final repo = MockExperienceRepository();
  when(repo.load).thenAnswer(
    (_) async => const Ok(
      ExperienceSnapshot(
        reservations: [],
        rsvps: [],
        membership: MembershipRow(
          tier: 'diamond',
          active: true,
          memberSince: 2026,
        ),
        profile: MemberProfileRow(details: {'drink': 'Old Fashioned'}),
      ),
    ),
  );
  final container = ProviderContainer(
    overrides: [
      ...await testOverrides(),
      experienceRepositoryProvider.overrideWithValue(repo),
      currentUserProvider.overrideWithValue(signedIn ? _user : null),
    ],
  );
  addTearDown(container.dispose);
  return (container, repo);
}

void main() {
  test('booking needs an account', () async {
    final (c, repo) = await _container(signedIn: false);
    final res = await c
        .read(experienceProvider.notifier)
        .book(venueId: 'nara', at: _at, party: '4', seating: 'Booth');
    expect(res, isA<Err<Booking>>());
    verifyNever(
      () => repo.book(
        venueId: any(named: 'venueId'),
        startsAt: any(named: 'startsAt'),
        party: any(named: 'party'),
        seating: any(named: 'seating'),
      ),
    );
  });

  test('a booking is saved with the server confirmation', () async {
    final (c, repo) = await _container(signedIn: true);
    when(
      () => repo.book(
        venueId: 'nara',
        startsAt: _at,
        party: '4',
        seating: 'Booth',
        occasion: any(named: 'occasion'),
        requests: any(named: 'requests'),
        tableCard: any(named: 'tableCard'),
      ),
    ).thenAnswer(
      (_) async => Ok(
        ReservationRow(
          id: 'r1',
          venueId: 'nara',
          startsAt: _at,
          party: '4',
          seating: 'Booth',
          confirmation: 'AB12CD34',
          cancelled: false,
        ),
      ),
    );
    final res = await c
        .read(experienceProvider.notifier)
        .book(
          venueId: 'nara',
          at: _at,
          party: '4',
          seating: 'Booth',
          occasion: 'None',
        );
    expect((res as Ok<Booking>).value.confirmation, 'AB12CD34');
    expect(c.read(experienceProvider).bookings.single.id, 'r1');
  });

  test('membership and profile come from the account', () async {
    final (c, _) = await _container(signedIn: true);
    await c.read(experienceProvider.notifier).refresh();
    final e = c.read(experienceProvider);
    expect(e.member, isTrue);
    expect(e.memberSince, 2026);
    expect(e.details['drink'], 'Old Fashioned');
  });

  test('a rejected invite code surfaces the server message', () async {
    final (c, repo) = await _container(signedIn: true);
    when(() => repo.redeemInvite('NOPE')).thenAnswer(
      (_) async =>
          const Err(ValidationFailure('We couldn’t verify that code.')),
    );
    final res = await c
        .read(experienceProvider.notifier)
        .activateMembership('NOPE');
    expect((res as Err<void>).failure.message, 'We couldn’t verify that code.');
  });
}
