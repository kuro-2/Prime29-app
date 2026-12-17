import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/src/supabase/failures.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// A table booking (`reservations`).
class ReservationRow {
  const new({
    required this.id,
    required this.venueId,
    required this.startsAt,
    required this.party,
    required this.seating,
    required this.confirmation,
    required this.cancelled,
    this.occasion,
    this.requests,
    this.tableCard = false,
  });

  factory fromRow(Map<String, dynamic> r) => ReservationRow(
    id: r['id'] as String,
    venueId: r['venue_id'] as String,
    startsAt: DateTime.parse(r['starts_at'] as String).toLocal(),
    party: r['party'] as String,
    seating: r['seating'] as String? ?? 'No preference',
    confirmation: r['confirmation'] as String,
    cancelled: r['status'] == 'cancelled',
    occasion: r['occasion'] as String?,
    requests: r['requests'] as String?,
    tableCard: r['table_card'] as bool? ?? false,
  );

  final String id;
  final String venueId;
  final DateTime startsAt;
  final String party;
  final String seating;
  final String confirmation;
  final bool cancelled;
  final String? occasion;
  final String? requests;
  final bool tableCard;
}

/// An event RSVP (`event_rsvps`).
class RsvpRow {
  const new({
    required this.eventId,
    required this.bringingGuest,
    required this.going,
  });

  factory fromRow(Map<String, dynamic> r) => RsvpRow(
    eventId: r['event_id'] as String,
    bringingGuest: r['bringing_guest'] as bool? ?? false,
    going: r['status'] == 'going',
  );

  final String eventId;
  final bool bringingGuest;
  final bool going;
}

/// The guest's membership of The Cut (`memberships`).
class MembershipRow {
  const new({
    required this.tier,
    required this.active,
    required this.memberSince,
  });

  factory fromRow(Map<String, dynamic> r) => MembershipRow(
    tier: r['tier'] as String,
    active: r['status'] == 'active',
    memberSince: (r['member_since'] as num).toInt(),
  );

  final String tier;
  final bool active;
  final int memberSince;
}

/// Member preferences, family and answers (`member_profiles`).
class MemberProfileRow {
  const new({
    this.family = const [],
    this.details = const {},
    this.nutrition = 'Hide',
    this.diet = const {},
    this.invites = const {'socials', 'tastings'},
    this.tableCard = true,
    this.newsletter = false,
    this.notifyBoatHouse = false,
  });

  factory fromRow(Map<String, dynamic> r) => MemberProfileRow(
    family: [
      for (final f in r['family'] as List? ?? const [])
        Map<String, dynamic>.from(f as Map),
    ],
    details: {
      for (final e in (r['details'] as Map? ?? const {}).entries)
        '${e.key}': '${e.value}',
    },
    nutrition: r['nutrition'] as String? ?? 'Hide',
    diet: {for (final d in r['diet'] as List? ?? const []) '$d'},
    invites: {for (final d in r['invites'] as List? ?? const []) '$d'},
    tableCard: r['table_card'] as bool? ?? true,
    newsletter: r['newsletter'] as bool? ?? false,
    notifyBoatHouse: r['notify_boathouse'] as bool? ?? false,
  );

  /// Family members as JSON objects (`name`, `rel`, `bday`, `diet`).
  final List<Map<String, dynamic>> family;
  final Map<String, String> details;
  final String nutrition;
  final Set<String> diet;
  final Set<String> invites;
  final bool tableCard;
  final bool newsletter;
  final bool notifyBoatHouse;

  Map<String, dynamic> toRow(String userId) => {
    'user_id': userId,
    'family': family,
    'details': details,
    'nutrition': nutrition,
    'diet': [...diet],
    'invites': [...invites],
    'table_card': tableCard,
    'newsletter': newsletter,
    'notify_boathouse': notifyBoatHouse,
  };
}

/// Everything the guest has in the experience tables.
class ExperienceSnapshot {
  const new({
    required this.reservations,
    required this.rsvps,
    this.membership,
    this.profile,
  });

  final List<ReservationRow> reservations;
  final List<RsvpRow> rsvps;
  final MembershipRow? membership;
  final MemberProfileRow? profile;
}

/// Reservations, RSVPs, The Cut membership and member profiles. Row Level
/// Security limits every call to the signed-in guest's own rows; bookings
/// are cancelled and invites redeemed through SQL functions.
class ExperienceRepository {
  new(this._db);

  final SupabaseClient _db;

  String get _uid {
    final id = _db.auth.currentUser?.id;
    if (id == null) throw const AuthFailure('Sign in first.');
    return id;
  }

  Future<Result<ExperienceSnapshot>> load() => guard(() async {
    final uid = _uid;
    final results = await Future.wait([
      _db
          .from('reservations')
          .select()
          .eq('user_id', uid)
          .order('starts_at', ascending: false)
          .limit(200),
      _db.from('event_rsvps').select().eq('user_id', uid),
      _db.from('memberships').select().eq('user_id', uid),
      _db.from('member_profiles').select().eq('user_id', uid),
    ]);
    final membership = results[2];
    final profile = results[3];
    return ExperienceSnapshot(
      reservations: [for (final r in results[0]) ReservationRow.fromRow(r)],
      rsvps: [for (final r in results[1]) RsvpRow.fromRow(r)],
      membership: membership.isEmpty
          ? null
          : MembershipRow.fromRow(membership.first),
      profile: profile.isEmpty ? null : MemberProfileRow.fromRow(profile.first),
    );
  });

  Future<Result<ReservationRow>> book({
    required String venueId,
    required DateTime startsAt,
    required String party,
    required String seating,
    String? occasion,
    String? requests,
    bool tableCard = false,
  }) => guard(() async {
    final row = await _db
        .from('reservations')
        .insert({
          'user_id': _uid,
          'venue_id': venueId,
          'starts_at': startsAt.toUtc().toIso8601String(),
          'party': party,
          'seating': seating,
          'occasion': occasion,
          'requests': requests,
          'table_card': tableCard,
        })
        .select()
        .single();
    return ReservationRow.fromRow(row);
  });

  Future<Result<void>> cancel(String reservationId) => guard(() async {
    await _db.rpc<dynamic>(
      'cancel_reservation',
      params: {'p_id': reservationId},
    );
  });

  Future<Result<void>> rsvp({
    required String eventId,
    required bool membersOnly,
    required bool bringingGuest,
  }) => guard(() async {
    await _db.from('event_rsvps').upsert({
      'user_id': _uid,
      'event_id': eventId,
      'members_only': membersOnly,
      'bringing_guest': bringingGuest,
      'status': 'going',
    }, onConflict: 'user_id,event_id');
  });

  Future<Result<void>> cancelRsvp(String eventId) => guard(() async {
    await _db
        .from('event_rsvps')
        .update({'status': 'cancelled'})
        .eq('user_id', _uid)
        .eq('event_id', eventId);
  });

  /// Redeems an invitation code; the server checks it was sent to the
  /// guest's verified email.
  Future<Result<MembershipRow>> redeemInvite(String code) => guard(() async {
    final row = await _db.rpc<dynamic>(
      'redeem_membership_invite',
      params: {'p_code': code},
    );
    return MembershipRow.fromRow(Map<String, dynamic>.from(row as Map));
  });

  Future<Result<void>> saveProfile(MemberProfileRow profile) => guard(() async {
    await _db.from('member_profiles').upsert(profile.toRow(_uid));
  });
}
