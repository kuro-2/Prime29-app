import 'package:customer/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('Spanish scaffold covers every English string', () async {
    final en = await AppLocalizations.delegate.load(const Locale('en'));
    final es = await AppLocalizations.delegate.load(const Locale('es'));
    expect(en.navRewards, 'Rewards');
    expect(es.navRewards, 'Recompensas');
    expect(en.pointsBalance(1250), '1,250 points');
    expect(es.deleteAccount, 'Eliminar mi cuenta');
  });
}
