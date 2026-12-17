// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navHome => 'Home';

  @override
  String get navReserve => 'Reserve';

  @override
  String get navOrder => 'Order';

  @override
  String get navEdit => 'The Edit';

  @override
  String get navCut => 'The Cut';

  @override
  String get addToCart => 'Add to Order';

  @override
  String get checkout => 'Checkout';

  @override
  String get placeOrder => 'Place Order';

  @override
  String get trackOrder => 'Track Order';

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
