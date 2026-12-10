import 'package:flutter_test/flutter_test.dart';
import 'package:merchant/features/orders/domain/board.dart';
import 'package:merchant/features/promotions/domain/promotion_draft.dart';
import 'package:merchant/features/settings/application/settings_controller.dart';
import 'package:merchant/features/settings/domain/zone_geometry.dart';
import 'package:prime29_core/prime29_core.dart';

const hoboken = (40.744, -74.032);

void main() {
  group('zone geometry', () {
    test('miles projection round-trips', () {
      final p = fromMiles(hoboken, (1.5, -2));
      final m = toMiles(hoboken, p);
      expect(m.$1, closeTo(1.5, 1e-9));
      expect(m.$2, closeTo(-2, 1e-9));
    });

    test('radius circle has the right area', () {
      final ring = circlePoints(hoboken, 2, segments: 96);
      // π r² = 12.57 sq mi; a 96-gon is within 0.1%.
      expect(areaSquareMiles(ring), closeTo(12.57, 0.05));
      expect(reachMiles(hoboken, ring), closeTo(2, 0.01));
      expect(containsPoint(ring, hoboken), isTrue);
      expect(containsPoint(ring, fromMiles(hoboken, (3, 0))), isFalse);
    });

    test('bow-tie shapes are rejected, squares are fine', () {
      final square = [
        fromMiles(hoboken, (-1, 1)),
        fromMiles(hoboken, (1, 1)),
        fromMiles(hoboken, (1, -1)),
        fromMiles(hoboken, (-1, -1)),
      ];
      final bowTie = [square[0], square[2], square[1], square[3]];
      expect(selfIntersects(square), isFalse);
      expect(selfIntersects(bowTie), isTrue);
      expect(zoneProblem(square), isNull);
      expect(zoneProblem(bowTie), contains('crosses itself'));
      expect(zoneProblem(square.take(2).toList()), contains('at least 3'));
      // Closed rings (as the server returns them) are handled.
      expect(openRing([...square, square.first]), hasLength(4));
      expect(areaSquareMiles([...square, square.first]), closeTo(4, 0.01));
    });
  });

  group('fees', () {
    FeeSetting fee({
      String type = 'service',
      String mode = 'flat',
      int? flat,
      int? bps,
      int? cap,
      int? threshold,
    }) => (
      type: type,
      active: true,
      mode: mode,
      flatCents: flat,
      pctBps: bps,
      capCents: cap,
      thresholdCents: threshold,
    );

    test('validates each mode', () {
      expect(feeProblem(fee(flat: 199)), isNull);
      expect(feeProblem(fee()), contains('amount'));
      expect(feeProblem(fee(mode: 'percent', bps: 500)), isNull);
      expect(feeProblem(fee(mode: 'percent', bps: 5000)), contains('30%'));
      expect(
        feeProblem(fee(mode: 'percent_capped', bps: 500)),
        contains('cap'),
      );
      expect(
        feeProblem(fee(type: 'small_order', flat: 200)),
        contains('order size'),
      );
      expect(
        feeProblem(fee(type: 'small_order', flat: 200, threshold: 1500)),
        isNull,
      );
    });
  });

  group('promotions', () {
    test('needs a code unless automatic, and validates values', () {
      const base = PromotionDraft(name: 'Welcome');
      expect(base.problem, contains('code'));
      expect(base.copyWith(code: () => 'WELCOME10').problem, isNull);
      expect(base.copyWith(autoApply: true).problem, isNull);
      expect(
        base.copyWith(code: () => 'two words').problem,
        contains('no spaces'),
      );
      expect(
        base.copyWith(autoApply: true, value: 20000).problem,
        contains('100%'),
      );
      expect(
        base.copyWith(autoApply: true, type: PromoType.bogo).problem,
        contains('items'),
      );
      expect(
        base
            .copyWith(
              autoApply: true,
              type: PromoType.freeDelivery,
              modes: {'pickup'},
            )
            .problem,
        contains('delivery'),
      );
    });

    test('row round-trips and normalises the code', () {
      final p = const PromotionDraft(name: 'Happy hour').copyWith(
        code: () => 'happy5',
        type: PromoType.amountOff,
        value: 500,
        minSubtotalCents: 2500,
        schedule: [(weekday: 5, starts: '15:00', ends: '18:00')],
        perCustomerLimit: () => 1,
      );
      final row = p.toRow('r1');
      expect(row['code'], 'HAPPY5');
      expect(row['value'], 500);
      expect(row['restaurant_id'], 'r1');
      expect(row.containsKey('id'), isFalse);
      final back = PromotionDraft.fromRow({...row, 'id': 'p1'});
      expect(back.id, 'p1');
      expect(back.schedule.single.weekday, 5);
      expect(back.perCustomerLimit, 1);
      expect(back.summary, r'$5 off orders over $25');
    });

    test('state follows dates and the pause switch', () {
      final now = DateTime(2030, 7, 2, 12);
      const p = PromotionDraft(name: 'x');
      expect(promoState(p, now), PromoState.live);
      expect(promoState(p.copyWith(active: false), now), PromoState.paused);
      expect(
        promoState(p.copyWith(startsAt: () => DateTime(2030, 8)), now),
        PromoState.scheduled,
      );
      expect(
        promoState(p.copyWith(endsAt: () => DateTime(2030, 7)), now),
        PromoState.ended,
      );
    });
  });

  test('courier label reflects provider status', () {
    final o = Order(
      id: 'o',
      restaurantId: 'r',
      locationId: 'l',
      shortCode: 'A1',
      mode: FulfillmentMode.delivery,
      status: OrderStatus.ready,
      createdAt: DateTime(2030),
    );
    expect(courierLabel(o), isNull);
    expect(
      courierLabel(
        o.copyWith(
          deliveryProvider: 'doordash',
          deliveryStatus: 'assigned',
          driverSnapshot: {'name': 'Ana'},
        ),
      ),
      'Ana (DoorDash) is on the way to you',
    );
    expect(
      courierLabel(o.copyWith(deliveryStatus: 'failed')),
      'Courier request failed',
    );
  });
}
