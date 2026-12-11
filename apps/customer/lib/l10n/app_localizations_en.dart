// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Menu';

  @override
  String get navBag => 'Bag';

  @override
  String get navSearch => 'Search';

  @override
  String get navOrders => 'Orders';

  @override
  String get navRewards => 'Rewards';

  @override
  String get navAccount => 'Account';

  @override
  String get addToCart => 'Add to bag';

  @override
  String get checkout => 'Checkout';

  @override
  String get placeOrder => 'Place order';

  @override
  String get trackOrder => 'Track order';

  @override
  String get deleteAccount => 'Delete my account';

  @override
  String get downloadData => 'Download my data';

  @override
  String pointsBalance(int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    return '$pointsString points';
  }

  @override
  String orderReadyAt(String time) {
    return 'Ready around $time';
  }
}
