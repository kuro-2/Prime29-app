import 'dart:async';
import 'dart:convert';

import 'package:customer/app/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';

/// A table booked from Reserve.
class Booking {
  const new({
    required this.id,
    required this.venueId,
    required this.at,
    required this.party,
    required this.seating,
    required this.confirmation,
    this.occasion,
    this.requests,
    this.tableCard = false,
    this.cancelled = false,
  });

  factory fromJson(Map<String, dynamic> j) => Booking(
    id: j['id'] as String,
    venueId: j['venue'] as String,
    at: DateTime.parse(j['at'] as String),
    party: j['party'] as String,
    seating: j['seating'] as String,
    confirmation: j['conf'] as String,
    occasion: j['occasion'] as String?,
    requests: j['requests'] as String?,
    tableCard: j['tableCard'] as bool? ?? false,
    cancelled: j['cancelled'] as bool? ?? false,
  );

  final String id;
  final String venueId;
  final DateTime at;
  final String party;
  final String seating;
  final String confirmation;
  final String? occasion;
  final String? requests;
  final bool tableCard;
  final bool cancelled;

  Map<String, dynamic> toJson() => {
    'id': id,
    'venue': venueId,
    'at': at.toIso8601String(),
    'party': party,
    'seating': seating,
    'conf': confirmation,
    'occasion': occasion,
    'requests': requests,
    'tableCard': tableCard,
    'cancelled': cancelled,
  };

  Booking cancel() => Booking(
    id: id,
    venueId: venueId,
    at: at,
    party: party,
    seating: seating,
    confirmation: confirmation,
    occasion: occasion,
    requests: requests,
    tableCard: tableCard,
    cancelled: true,
  );
}

/// Someone on a family membership.
class FamilyMember {
  const new({
    required this.name,
    required this.relation,
    this.birthday,
    this.diet = const [],
  });

  factory fromJson(Map<String, dynamic> j) => FamilyMember(
    name: j['name'] as String,
    relation: j['rel'] as String,
    birthday: j['bday'] as String?,
    diet: [...(j['diet'] as List? ?? const []).cast<String>()],
  );

  final String name;
  final String relation;
  final String? birthday;
  final List<String> diet;

  Map<String, dynamic> toJson() => {
    'name': name,
    'rel': relation,
    'bday': birthday,
    'diet': diet,
  };
}

/// One concierge line.
class ChatLine {
  const new({required this.fromMe, required this.text});

  factory fromJson(Map<String, dynamic> j) =>
      ChatLine(fromMe: j['me'] as bool, text: j['t'] as String);

  final bool fromMe;
  final String text;

  Map<String, dynamic> toJson() => {'me': fromMe, 't': text};
}

/// The guest's PCD experience: reservations, The Cut. Socials RSVP,
/// membership, family and member preferences (saved to their account and
/// cached on the phone), plus review dismissals and concierge history
/// (phone only).
class Experience {
  const new({
    this.bookings = const [],
    this.rsvpGuest,
    this.member = false,
    this.memberSince,
    this.family = const [],
    this.nutrition = 'Hide',
    this.diet = const {},
    this.invites = const {'socials', 'tastings'},
    this.details = const {},
    this.tableCard = true,
    this.newsletter = false,
    this.notifyBoatHouse = false,
    this.reviewed = const {},
    this.chats = const [],
  });

  factory fromJson(Map<String, dynamic> j) => Experience(
    bookings: [
      for (final b in (j['bookings'] as List? ?? const []))
        Booking.fromJson((b as Map).cast()),
    ],
    rsvpGuest: j['rsvp'] as bool?,
    member: j['member'] as bool? ?? false,
    memberSince: j['since'] as int?,
    family: [
      for (final f in (j['family'] as List? ?? const []))
        FamilyMember.fromJson((f as Map).cast()),
    ],
    nutrition: j['nutrition'] as String? ?? 'Hide',
    diet: {...(j['diet'] as List? ?? const []).cast<String>()},
    invites: {
      ...(j['invites'] as List? ?? const ['socials', 'tastings'])
          .cast<String>(),
    },
    details: {...(j['details'] as Map? ?? const {}).cast<String, String>()},
    tableCard: j['tableCard'] as bool? ?? true,
    newsletter: j['newsletter'] as bool? ?? false,
    notifyBoatHouse: j['boatHouse'] as bool? ?? false,
    reviewed: {...(j['reviewed'] as List? ?? const []).cast<String>()},
    chats: [
      for (final c in (j['chats'] as List? ?? const []))
        [for (final l in (c as List)) ChatLine.fromJson((l as Map).cast())],
    ],
  );

  final List<Booking> bookings;

  /// RSVP to The Cut. Socials: null = not going, else whether +1.
  final bool? rsvpGuest;

  /// The Cut membership (activated with an invitation).
  final bool member;
  final int? memberSince;
  final List<FamilyMember> family;

  /// Nutrition on menus: Macros, Insulin or Hide.
  final String nutrition;
  final Set<String> diet;
  final Set<String> invites;

  /// Member profile answers keyed by question id.
  final Map<String, String> details;
  final bool tableCard;
  final bool newsletter;
  final bool notifyBoatHouse;

  /// Orders (or bookings) already rated or dismissed in the review prompt.
  final Set<String> reviewed;

  /// Past concierge chats, newest first.
  final List<List<ChatLine>> chats;

  List<Booking> get activeBookings => [
    for (final b in bookings)
      if (!b.cancelled) b,
  ]..sort((a, b) => a.at.compareTo(b.at));

  Map<String, dynamic> toJson() => {
    'bookings': [for (final b in bookings) b.toJson()],
    'rsvp': rsvpGuest,
    'member': member,
    'since': memberSince,
    'family': [for (final f in family) f.toJson()],
    'nutrition': nutrition,
    'diet': [...diet],
    'invites': [...invites],
    'details': details,
    'tableCard': tableCard,
    'newsletter': newsletter,
    'boatHouse': notifyBoatHouse,
    'reviewed': [...reviewed],
    'chats': [
      for (final c in chats) [for (final l in c) l.toJson()],
    ],
  };

  Experience copyWith({
    List<Booking>? bookings,
    bool? rsvpGuest,
    bool clearRsvp = false,
    bool? member,
    int? memberSince,
    List<FamilyMember>? family,
    String? nutrition,
    Set<String>? diet,
    Set<String>? invites,
    Map<String, String>? details,
    bool? tableCard,
    bool? newsletter,
    bool? notifyBoatHouse,
    Set<String>? reviewed,
    List<List<ChatLine>>? chats,
  }) => Experience(
    bookings: bookings ?? this.bookings,
    rsvpGuest: clearRsvp ? null : (rsvpGuest ?? this.rsvpGuest),
    member: member ?? this.member,
    memberSince: memberSince ?? this.memberSince,
    family: family ?? this.family,
    nutrition: nutrition ?? this.nutrition,
    diet: diet ?? this.diet,
    invites: invites ?? this.invites,
    details: details ?? this.details,
    tableCard: tableCard ?? this.tableCard,
    newsletter: newsletter ?? this.newsletter,
    notifyBoatHouse: notifyBoatHouse ?? this.notifyBoatHouse,
    reviewed: reviewed ?? this.reviewed,
    chats: chats ?? this.chats,
  );
}

/// Member profile questions (Member Profile on the profile page).
const List<({String group, String id, String label, String hint})>
memberQuestions = [
  (
    group: 'At the table',
    id: 'drink',
    label: 'Usual drink',
    hint: 'e.g. Old Fashioned, rye',
  ),
  (
    group: 'At the table',
    id: 'water',
    label: 'Water',
    hint: 'Still, sparkling or tap',
  ),
  (
    group: 'At the table',
    id: 'seat',
    label: 'Favorite seat',
    hint: 'e.g. a booth by the window',
  ),
  (
    group: 'At the table',
    id: 'steak',
    label: 'Steak temperature',
    hint: 'e.g. medium rare',
  ),
  (
    group: 'At the table',
    id: 'wine',
    label: 'Wine you love',
    hint: 'e.g. Napa Cabernet',
  ),
  (
    group: 'At the table',
    id: 'server',
    label: 'Favorite server',
    hint: 'Name and restaurant',
  ),
  (
    group: 'Celebrations',
    id: 'birthday',
    label: 'Birthday',
    hint: 'e.g. March 4',
  ),
  (
    group: 'Celebrations',
    id: 'anniversary',
    label: 'Anniversary',
    hint: 'e.g. June 12',
  ),
  (
    group: 'Celebrations',
    id: 'partner',
    label: 'Partner’s name',
    hint: 'So we can greet them',
  ),
  (
    group: 'Celebrations',
    id: 'dessert',
    label: 'Celebration dessert',
    hint: 'e.g. Fried Oreos',
  ),
  (
    group: 'Good to know',
    id: 'dislikes',
    label: 'Dislikes',
    hint: 'Anything you’d rather skip',
  ),
  (
    group: 'Good to know',
    id: 'music',
    label: 'Music',
    hint: 'Jazz Friday or DJ night?',
  ),
  (
    group: 'Good to know',
    id: 'parking',
    label: 'Parking',
    hint: 'Valet or self-park',
  ),
  (
    group: 'Good to know',
    id: 'work',
    label: 'Work',
    hint: 'For business dinners',
  ),
];

/// Members profile completion counts these plus nutrition and diet.
int profileTotal() => memberQuestions.length + 2;

final NotifierProvider<ExperienceController, Experience> experienceProvider =
    NotifierProvider<ExperienceController, Experience>(
      ExperienceController.new,
    );

class ExperienceController extends Notifier<Experience> {
  static const _key = 'pcd.experience.v1';

  /// The members-only Socials event (pcd_content `events`).
  static const socialsEventId = 'socials-01';

  Timer? _profileSave;

  @override
  Experience build() {
    ref
      ..onDispose(() => _profileSave?.cancel())
      // Signing in (or switching accounts) pulls the account's copy.
      ..listen(currentUserProvider.select((u) => u?.id), (before, after) {
        if (after != null && after != before) unawaited(refresh());
      });
    if (ref.read(currentUserProvider) != null) {
      unawaited(Future.microtask(refresh));
    }
    final raw = ref.read(prefsProvider).getString(_key);
    if (raw == null) return const Experience();
    try {
      return Experience.fromJson(
        (jsonDecode(raw) as Map).cast<String, dynamic>(),
      );
    } on Object {
      return const Experience();
    }
  }

  ExperienceRepository get _repo => ref.read(experienceRepositoryProvider);

  bool get _signedIn => ref.read(currentUserProvider) != null;

  void _set(Experience next) {
    state = next;
    unawaited(
      ref.read(prefsProvider).setString(_key, jsonEncode(next.toJson())),
    );
  }

  /// Replaces the cached copy with the account's reservations, RSVP,
  /// membership and member profile. Review dismissals and concierge chats
  /// stay on the phone.
  Future<void> refresh() async {
    if (!_signedIn) return;
    final res = await _repo.load();
    if (res case Ok(value: final s)) {
      final socials = [
        for (final r in s.rsvps)
          if (r.eventId == socialsEventId && r.going) r,
      ];
      final p = s.profile;
      final m = s.membership;
      _set(
        state.copyWith(
          bookings: [
            for (final r in s.reservations.reversed)
              Booking(
                id: r.id,
                venueId: r.venueId,
                at: r.startsAt,
                party: r.party,
                seating: r.seating,
                confirmation: r.confirmation,
                occasion: r.occasion,
                requests: r.requests,
                tableCard: r.tableCard,
                cancelled: r.cancelled,
              ),
          ],
          rsvpGuest: socials.isEmpty ? null : socials.first.bringingGuest,
          clearRsvp: socials.isEmpty,
          member: m?.active ?? false,
          memberSince: m?.memberSince,
          family: p == null
              ? null
              : [for (final f in p.family) FamilyMember.fromJson(f)],
          nutrition: p?.nutrition,
          diet: p?.diet,
          invites: p?.invites,
          details: p?.details,
          tableCard: p?.tableCard,
          newsletter: p?.newsletter,
          notifyBoatHouse: p?.notifyBoatHouse,
        ),
      );
    }
  }

  /// Saves member preferences to the account, a moment after the last
  /// change so a run of taps is one write.
  void _setProfile(Experience next) {
    _set(next);
    if (!_signedIn) return;
    _profileSave?.cancel();
    _profileSave = Timer(const Duration(milliseconds: 800), () {
      final e = state;
      unawaited(
        _repo.saveProfile(
          MemberProfileRow(
            family: [for (final f in e.family) f.toJson()],
            details: e.details,
            nutrition: e.nutrition,
            diet: e.diet,
            invites: e.invites,
            tableCard: e.tableCard,
            newsletter: e.newsletter,
            notifyBoatHouse: e.notifyBoatHouse,
          ),
        ),
      );
    });
  }

  /// Books a table on the guest's account.
  Future<Result<Booking>> book({
    required String venueId,
    required DateTime at,
    required String party,
    required String seating,
    String? occasion,
    String? requests,
    bool tableCard = false,
  }) async {
    if (!_signedIn) {
      return const Err(AuthFailure('Sign in to book a table.'));
    }
    final res = await _repo.book(
      venueId: venueId,
      startsAt: at,
      party: party,
      seating: seating,
      occasion: occasion == 'None' ? null : occasion,
      requests: requests == null || requests.trim().isEmpty
          ? null
          : requests.trim(),
      tableCard: tableCard,
    );
    switch (res) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final r):
        final booking = Booking(
          id: r.id,
          venueId: r.venueId,
          at: r.startsAt,
          party: r.party,
          seating: r.seating,
          confirmation: r.confirmation,
          occasion: r.occasion,
          requests: r.requests,
          tableCard: r.tableCard,
        );
        _set(state.copyWith(bookings: [...state.bookings, booking]));
        return Ok(booking);
    }
  }

  Future<Result<void>> cancelBooking(String id) async {
    if (_signedIn) {
      final res = await _repo.cancel(id);
      if (res is Err<void>) return res;
    }
    _set(
      state.copyWith(
        bookings: [
          for (final b in state.bookings)
            if (b.id == id) b.cancel() else b,
        ],
      ),
    );
    return const Ok(null);
  }

  /// RSVPs to The Cut. Socials (members only).
  Future<Result<void>> rsvp({required bool guest}) async {
    if (!_signedIn) {
      return const Err(AuthFailure('Sign in to RSVP.'));
    }
    final res = await _repo.rsvp(
      eventId: socialsEventId,
      membersOnly: true,
      bringingGuest: guest,
    );
    if (res is Ok<void>) _set(state.copyWith(rsvpGuest: guest));
    return res;
  }

  Future<Result<void>> cancelRsvp() async {
    if (_signedIn) {
      final res = await _repo.cancelRsvp(socialsEventId);
      if (res is Err<void>) return res;
    }
    _set(state.copyWith(clearRsvp: true));
    return const Ok(null);
  }

  /// Redeems an invitation code; the server checks it.
  Future<Result<void>> activateMembership(String code) async {
    if (!_signedIn) {
      return const Err(AuthFailure('Sign in first.'));
    }
    final res = await _repo.redeemInvite(code);
    switch (res) {
      case Err(:final failure):
        return Err(failure);
      case Ok(value: final m):
        _set(state.copyWith(member: m.active, memberSince: m.memberSince));
        unawaited(refresh());
        return const Ok(null);
    }
  }

  void addFamily(FamilyMember m) =>
      _setProfile(state.copyWith(family: [...state.family, m]));

  void removeFamily(int index) =>
      _setProfile(state.copyWith(family: [...state.family]..removeAt(index)));

  void setNutrition(String v) => _setProfile(state.copyWith(nutrition: v));

  void toggleDiet(String v) => _setProfile(
    state.copyWith(
      diet: state.diet.contains(v)
          ? ({...state.diet}..remove(v))
          : {...state.diet, v},
    ),
  );

  void toggleInvite(String v) => _setProfile(
    state.copyWith(
      invites: state.invites.contains(v)
          ? ({...state.invites}..remove(v))
          : {...state.invites, v},
    ),
  );

  void setDetail(String id, String value) {
    final next = {...state.details};
    if (value.trim().isEmpty) {
      next.remove(id);
    } else {
      next[id] = value.trim();
    }
    _setProfile(state.copyWith(details: next));
  }

  void setTableCard({required bool on}) =>
      _setProfile(state.copyWith(tableCard: on));

  void subscribe() => _setProfile(state.copyWith(newsletter: true));

  void notifyBoatHouse() => _setProfile(state.copyWith(notifyBoatHouse: true));

  void markReviewed(String id) =>
      _set(state.copyWith(reviewed: {...state.reviewed, id}));

  void archiveChat(List<ChatLine> chat) {
    if (!chat.any((l) => l.fromMe)) return;
    _set(state.copyWith(chats: [chat, ...state.chats].take(20).toList()));
  }

  /// Signing out forgets this person's on-device copy (their account keeps
  /// reservations, membership and profile).
  void clear() {
    _profileSave?.cancel();
    _set(const Experience());
  }
}

/// A signed-in member of The Cut.
final Provider<bool> isMemberProvider = Provider<bool>(
  (ref) =>
      ref.watch(currentUserProvider) != null &&
      ref.watch(experienceProvider.select((e) => e.member)),
);
