import 'dart:convert';

import 'package:customer/features/pcd/application/experience_controller.dart';
import 'package:customer/features/pcd/domain/pcd_content.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

/// The table being looked for: day, party and time (Reserve's three boxes
/// and the booking form share it).
class ReserveDraft {
  const new({required this.day, this.party = '2', this.time = '7:30 PM'});

  /// Midnight of the chosen day.
  final DateTime day;
  final String party;
  final String time;

  ReserveDraft copyWith({DateTime? day, String? party, String? time}) =>
      ReserveDraft(
        day: day ?? this.day,
        party: party ?? this.party,
        time: time ?? this.time,
      );

  DateTime get at => atTime(day, time);
}

final NotifierProvider<ReserveDraftController, ReserveDraft>
reserveDraftProvider = NotifierProvider<ReserveDraftController, ReserveDraft>(
  ReserveDraftController.new,
);

class ReserveDraftController extends Notifier<ReserveDraft> {
  @override
  ReserveDraft build() {
    final now = DateTime.now();
    return ReserveDraft(day: DateTime(now.year, now.month, now.day));
  }

  void setDay(DateTime day) => state = state.copyWith(day: day);
  void setParty(String party) => state = state.copyWith(party: party);
  void setTime(String time) => state = state.copyWith(time: time);
}

/// Seatings offered every evening.
const List<String> seatingTimes = [
  '5:00 PM',
  '5:30 PM',
  '6:00 PM',
  '6:30 PM',
  '7:00 PM',
  '7:30 PM',
  '8:00 PM',
  '8:30 PM',
  '9:00 PM',
];

final DateFormat _clock = DateFormat('h:mm a', 'en_US');

DateTime atTime(DateTime day, String time) {
  final t = _clock.parse(time);
  return DateTime(day.year, day.month, day.day, t.hour, t.minute);
}

/// The next 14 days from [now], at midnight.
List<DateTime> bookableDays(DateTime now) => [
  for (var i = 0; i < 14; i++) DateTime(now.year, now.month, now.day + i),
];

String dayLabel(DateTime day, DateTime now) {
  final today = DateTime(now.year, now.month, now.day);
  final diff = day.difference(today).inDays;
  if (diff == 0) return 'Tonight';
  if (diff == 1) return 'Tomorrow';
  return DateFormat('EEE, MMM d', 'en_US').format(day);
}

String guestsLabel(String party) => party == '1' ? '1 guest' : '$party guests';

/// "Fri, Jan 15 · 7:30 PM"
String bookingLine(DateTime at) =>
    DateFormat("EEE, MMM d '·' h:mm a", 'en_US').format(at);

/// Times still open on [day] (passed seatings drop off tonight).
List<String> openTimes(DateTime day, DateTime now) => [
  for (final t in seatingTimes)
    if (atTime(day, t).isAfter(now.add(const Duration(minutes: 30)))) t,
];

/// Shares an .ics so the guest can add it to any calendar app. Nothing is
/// sent anywhere until they choose an app.
Future<void> addToCalendar({
  required String title,
  required DateTime start,
  required String location,
  Duration length = const Duration(hours: 2),
  String? notes,
}) async {
  String stamp(DateTime t) =>
      '${DateFormat("yyyyMMdd'T'HHmmss").format(t.toUtc())}Z';
  String esc(String v) => v
      .replaceAll(r'\', r'\\')
      .replaceAll(',', r'\,')
      .replaceAll(';', r'\;')
      .replaceAll('\n', r'\n');
  final ics = [
    'BEGIN:VCALENDAR',
    'VERSION:2.0',
    'PRODID:-//Prime Concepts Detroit//App//EN',
    'BEGIN:VEVENT',
    'UID:${start.millisecondsSinceEpoch}@primeconceptsdetroit.com',
    'DTSTAMP:${stamp(DateTime.now())}',
    'DTSTART:${stamp(start)}',
    'DTEND:${stamp(start.add(length))}',
    'SUMMARY:${esc(title)}',
    'LOCATION:${esc(location)}',
    if (notes != null) 'DESCRIPTION:${esc(notes)}',
    'BEGIN:VALARM',
    'TRIGGER:-PT2H',
    'ACTION:DISPLAY',
    'DESCRIPTION:${esc(title)}',
    'END:VALARM',
    'END:VEVENT',
    'END:VCALENDAR',
  ].join('\r\n');
  await SharePlus.instance.share(
    ShareParams(
      files: [
        XFile.fromData(
          Uint8List.fromList(utf8.encode(ics)),
          mimeType: 'text/calendar',
          name: 'reservation.ics',
        ),
      ],
      fileNameOverrides: const ['reservation.ics'],
      title: title,
    ),
  );
}

Future<void> addBookingToCalendar(Booking b) {
  final v = venueById(b.venueId);
  return addToCalendar(
    title: 'Dinner at ${v.name}',
    start: b.at,
    location: v.address,
    notes:
        '${guestsLabel(b.party)} · ${b.seating} · '
        'Confirmation #${b.confirmation}',
  );
}

/// Opens Apple Maps on iOS, Google Maps elsewhere.
Future<void> openDirections(String address) {
  final q = Uri.encodeQueryComponent(address);
  final ios = defaultTargetPlatform == TargetPlatform.iOS;
  return launchUrl(
    Uri.parse(
      ios
          ? 'https://maps.apple.com/?q=$q'
          : 'https://www.google.com/maps/search/?api=1&query=$q',
    ),
    mode: LaunchMode.externalApplication,
  );
}

Future<void> callPhone(String phone) {
  final digits = phone.replaceAll(RegExp('[^0-9+]'), '');
  return launchUrl(Uri.parse('tel:$digits'));
}

Future<void> sendEmail(String to, {String? subject}) => launchUrl(
  Uri(
    scheme: 'mailto',
    path: to,
    query: subject == null ? null : 'subject=${Uri.encodeComponent(subject)}',
  ),
);
