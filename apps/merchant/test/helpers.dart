import 'dart:ui' show Size;

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/orders/application/board_providers.dart';
import 'package:mocktail/mocktail.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MockMerchantRepository extends Mock implements MerchantRepository;

class FakeChime implements Chime {
  int starts = 0;
  bool playing = false;

  @override
  Future<void> start({double volume = 1}) async {
    starts++;
    playing = true;
  }

  @override
  Future<void> stop() async => playing = false;
}

/// iPad Pro 11" landscape at 2x.
void useIpadLandscape(WidgetTester tester) {
  tester.view
    ..physicalSize = const Size(2388, 1668)
    ..devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

const place = WorkPlace(
  restaurantId: 'r-tonys',
  restaurantName: "Tony's Pizza",
  restaurantStatus: 'live',
  role: MemberRole.manager,
  locationId: 'l-hoboken',
  locationName: 'Hoboken',
);

Future<List<Override>> merchantOverrides({
  required MerchantRepository repo,
  required Chime chime,
  List<Order> orders = const [],
  DateTime? now,
}) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  final clock = now ?? DateTime(2030, 7, 2, 18, 30);
  return [
    prefsProvider.overrideWithValue(prefs),
    clockProvider.overrideWithValue(() => clock),
    merchantRepositoryProvider.overrideWithValue(repo),
    workplacesProvider.overrideWith((ref) async => [place]),
    boardOrdersProvider.overrideWith((ref) => Stream.value(orders)),
    boardNowProvider.overrideWith((ref) => Stream.value(clock)),
    storeStateProvider.overrideWith(
      (ref) async => const StoreState(
        override: 'auto',
        busyExtraMinutes: 0,
        defaultPrepMinutes: 20,
        autoAccept: false,
      ),
    ),
    chimeProvider.overrideWithValue(chime),
    wakelockProvider.overrideWithValue((_) async {}),
  ];
}
