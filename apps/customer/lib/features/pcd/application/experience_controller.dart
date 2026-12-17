import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:customer/app/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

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

/// Everything in the experience that has no server yet: reservations
/// (until OpenTable/Resy sync), event RSVPs, The Cut membership, family,
/// member preferences, concierge history. Kept on the device only.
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

  @override
  Experience build() {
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

  void _set(Experience next) {
    state = next;
    unawaited(
      ref.read(prefsProvider).setString(_key, jsonEncode(next.toJson())),
    );
  }

  /// Books a table and returns it.
  Booking book({
    required String venueId,
    required DateTime at,
    required String party,
    required String seating,
    String? occasion,
    String? requests,
    bool tableCard = false,
  }) {
    final rnd = math.Random();
    final booking = Booking(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      venueId: venueId,
      at: at,
      party: party,
      seating: seating,
      confirmation: List.generate(6, (_) => rnd.nextInt(10)).join(),
      occasion: occasion == 'None' ? null : occasion,
      requests: requests == null || requests.trim().isEmpty
          ? null
          : requests.trim(),
      tableCard: tableCard,
    );
    _set(state.copyWith(bookings: [...state.bookings, booking]));
    return booking;
  }

  void cancelBooking(String id) => _set(
    state.copyWith(
      bookings: [
        for (final b in state.bookings)
          if (b.id == id) b.cancel() else b,
      ],
    ),
  );

  void rsvp({required bool guest}) => _set(state.copyWith(rsvpGuest: guest));

  void cancelRsvp() => _set(state.copyWith(clearRsvp: true));

  void activateMembership() =>
      _set(state.copyWith(member: true, memberSince: DateTime.now().year));

  void endMembership() => _set(state.copyWith(member: false));

  void addFamily(FamilyMember m) =>
      _set(state.copyWith(family: [...state.family, m]));

  void removeFamily(int index) =>
      _set(state.copyWith(family: [...state.family]..removeAt(index)));

  void setNutrition(String v) => _set(state.copyWith(nutrition: v));

  void toggleDiet(String v) => _set(
    state.copyWith(
      diet: state.diet.contains(v)
          ? ({...state.diet}..remove(v))
          : {...state.diet, v},
    ),
  );

  void toggleInvite(String v) => _set(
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
    _set(state.copyWith(details: next));
  }

  void setTableCard({required bool on}) => _set(state.copyWith(tableCard: on));

  void subscribe() => _set(state.copyWith(newsletter: true));

  void notifyBoatHouse() => _set(state.copyWith(notifyBoatHouse: true));

  void markReviewed(String id) =>
      _set(state.copyWith(reviewed: {...state.reviewed, id}));

  void archiveChat(List<ChatLine> chat) {
    if (!chat.any((l) => l.fromMe)) return;
    _set(state.copyWith(chats: [chat, ...state.chats].take(20).toList()));
  }

  /// Signing out forgets this person's on-device data.
  void clear() => _set(const Experience());
}

/// A signed-in member of The Cut.
final Provider<bool> isMemberProvider = Provider<bool>(
  (ref) =>
      ref.watch(currentUserProvider) != null &&
      ref.watch(experienceProvider.select((e) => e.member)),
);
