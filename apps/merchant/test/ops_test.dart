import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant/app/router.dart';
import 'package:merchant/features/reports/domain/ops_text.dart';
import 'package:prime29_data/prime29_data.dart';

void main() {
  group('report helpers', () {
    test('deltas vs the previous period', () {
      expect(delta(120, 100, 'prior 7 days'), ('+20% vs prior 7 days', true));
      expect(delta(80, 100, 'yesterday'), ('-20% vs yesterday', false));
      expect(delta(5, 0, 'yesterday'), isNull);
      expect(delta(100, 100, 'yesterday'), ('Same as yesterday', true));
    });

    test('ranges end today and are inclusive', () {
      final r = rangeFor(RangePreset.week, DateTime(2026, 12, 11, 21));
      expect(r.from, DateTime(2026, 12, 5));
      expect(r.to, DateTime(2026, 12, 11));
      expect(
        rangeFor(RangePreset.today, DateTime(2026, 12, 11)).from,
        DateTime(2026, 12, 11),
      );
      expect(priorLabel(1), 'yesterday');
    });

    test('hours read the US way', () {
      expect(hourLabel(0), '12 AM');
      expect(hourLabel(12), '12 PM');
      expect(hourLabel(18), '6 PM');
      expect(
        busiestHour(const [
          (hour: 12, orders: 3, salesCents: 4000),
          (hour: 18, orders: 4, salesCents: 9000),
        ]),
        18,
      );
      expect(busiestHour(const []), isNull);
      expect(percent(0.426), '43%');
      expect(percent(null), '—');
    });
  });

  group('CSV exports', () {
    test('customers flag marketing opt-ins', () {
      final csv = customersCsv([
        const CustomerSummary(
          userId: 'u',
          name: 'Gina, G',
          email: 'g@example.com',
          ordersCount: 2,
          lifetimeCents: 4860,
          marketingEmail: true,
        ),
      ]);
      final lines = csv.split('\n');
      expect(lines.first, startsWith('name,email,phone,orders,lifetime_spend'));
      expect(lines[1], contains('"Gina, G"'));
      expect(lines[1], contains('48.60'));
      expect(lines[1], endsWith('yes,no'));
    });

    test('orders turn cents into dollars', () {
      final csv = ordersCsv([
        {
          'short_code': 'K7Q2',
          'total_cents': 2430,
          'tip_cents': 300,
          'loyalty_member': true,
          'promo_code': null,
        },
      ]);
      final lines = csv.split('\n');
      expect(lines.first, contains('total'));
      expect(lines.first, isNot(contains('_cents')));
      expect(lines[1], startsWith('K7Q2'));
      expect(lines[1], contains('24.30'));
      expect(lines[1], contains('yes'));
    });
  });

  test('activity log lines', () {
    AuditEntry e(
      String action,
      Map<String, dynamic> after, [
      Map<String, dynamic>? before,
    ]) => AuditEntry(
      id: 'a',
      action: action,
      entity: 'x',
      actorName: 'Olive',
      createdAt: DateTime(2026),
      after: after,
      before: before,
    );
    expect(
      auditLine(e('order.refund', {'amount_cents': 400, 'reason': 'knots'})),
      r'Refunded $4.00 — knots',
    );
    expect(
      auditLine(
        e(
          'price.change',
          {'price_cents': 649, 'name': 'Knots'},
          {'price_cents': 599},
        ),
      ),
      r'Knots: $5.99 → $6.49',
    );
    expect(
      auditLine(e('loyalty.adjust', {'points': -50})),
      'Removed 50 points',
    );
    expect(
      auditLine(e('staff.invite', {'email': 'a@b.co', 'role': 'staff'})),
      'Invited a@b.co as staff',
    );
    expect(auditLine(e('something.new', {})), 'something · new');
  });

  test('/admin is only for platform admins', () {
    const one = AsyncData<List<Object?>>([1]);
    expect(
      merchantRedirect(
        location: '/admin',
        signedIn: true,
        places: one,
        hasLocation: true,
      ),
      '/orders',
    );
    expect(
      merchantRedirect(
        location: '/admin',
        signedIn: true,
        places: const AsyncData([]),
        hasLocation: false,
        isAdmin: true,
      ),
      isNull,
    );
    expect(
      merchantRedirect(
        location: '/sign-in',
        signedIn: true,
        places: const AsyncData([]),
        hasLocation: false,
        isAdmin: true,
      ),
      '/admin',
    );
  });
}
