import 'dart:convert';

import 'package:customer/features/account/application/account_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('deletion blockers read as friendly copy', () {
    expect(deletionBlockerText('active_order'), contains('order in progress'));
    expect(deletionBlockerText('sole_owner'), contains('only owner'));
    expect(deletionBlockerText('mystery'), contains("can't delete"));
  });

  test('exports are dated, readable JSON', () {
    expect(
      exportFileName(DateTime(2026, 12, 11, 22)),
      'prime29-data-2026-12-11.json',
    );
    final text = exportJson({
      'orders': [
        {'code': 'K7Q2', 'total_cents': 2430},
      ],
    });
    expect(text, contains('\n  "orders"'));
    expect(jsonDecode(text), {
      'orders': [
        {'code': 'K7Q2', 'total_cents': 2430},
      ],
    });
  });
}
