// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get navHome => 'Inicio';

  @override
  String get navReserve => 'Reservar';

  @override
  String get navOrder => 'Pedir';

  @override
  String get navEdit => 'The Edit';

  @override
  String get navCut => 'The Cut';

  @override
  String get addToCart => 'Agregar al pedido';

  @override
  String get checkout => 'Pagar';

  @override
  String get placeOrder => 'Hacer pedido';

  @override
  String get trackOrder => 'Seguir pedido';

  @override
  String get deleteAccount => 'Eliminar mi cuenta';

  @override
  String get downloadData => 'Descargar mis datos';

  @override
  String pointsBalance(int points) {
    final intl.NumberFormat pointsNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String pointsString = pointsNumberFormat.format(points);

    return '$pointsString puntos';
  }

  @override
  String orderReadyAt(String time) {
    return 'Listo alrededor de las $time';
  }
}
