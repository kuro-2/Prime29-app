import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:merchant/app/router.dart';
import 'package:merchant/features/orders/domain/board.dart';
import 'package:prime29_core/prime29_core.dart';

Order order(
  String id,
  OrderStatus status, {
  DateTime? created,
  DateTime? promised,
  DateTime? scheduled,
  DateTime? completed,
  FulfillmentMode mode = FulfillmentMode.pickup,
  String? instructions,
  List<OrderItem> items = const [],
}) => Order(
  id: id,
  shortCode: id.toUpperCase(),
  restaurantId: 'r',
  locationId: 'l',
  mode: mode,
  status: status,
  createdAt: created ?? DateTime(2030, 7, 2, 18),
  promisedAt: promised,
  scheduledFor: scheduled,
  completedAt: completed,
  instructions: instructions,
  orderItems: items,
);

void main() {
  final now = DateTime(2030, 7, 2, 18, 30);

  group('lanes', () {
    test('statuses map to New / Preparing / Ready / Completed', () {
      final lanes = Board.group([
        order('a', OrderStatus.placed),
        order('b', OrderStatus.accepted),
        order('c', OrderStatus.preparing),
        order('d', OrderStatus.ready),
        order('e', OrderStatus.outForDelivery),
        order('f', OrderStatus.pickedUp),
        order('g', OrderStatus.cancelled),
        order('h', OrderStatus.pendingPayment),
      ], now);
      expect(lanes[BoardLane.fresh]!.map((o) => o.id), ['a']);
      expect(lanes[BoardLane.preparing]!.map((o) => o.id), ['b', 'c']);
      expect(lanes[BoardLane.ready]!.map((o) => o.id), ['d', 'e']);
      expect(lanes[BoardLane.completed]!.map((o) => o.id), ['f', 'g']);
    });

    test('scheduled orders wait in Later until scheduled_for − lead', () {
      final s = order(
        's',
        OrderStatus.placed,
        scheduled: DateTime(2030, 7, 2, 19, 30),
      );
      expect(Board.laneOf(s, now, leadMinutes: 30), BoardLane.later);
      expect(
        Board.laneOf(s, DateTime(2030, 7, 2, 19), leadMinutes: 30),
        BoardLane.fresh,
      );
    });

    test('active lanes are FIFO by due time; completed newest first', () {
      final lanes = Board.group([
        order(
          'late',
          OrderStatus.placed,
          promised: DateTime(2030, 7, 2, 18, 50),
        ),
        order(
          'soon',
          OrderStatus.placed,
          promised: DateTime(2030, 7, 2, 18, 40),
        ),
        order('old', OrderStatus.pickedUp, completed: DateTime(2030, 7, 2, 17)),
        order('new', OrderStatus.pickedUp, completed: DateTime(2030, 7, 2, 18)),
      ], now);
      expect(lanes[BoardLane.fresh]!.map((o) => o.id), ['soon', 'late']);
      expect(lanes[BoardLane.completed]!.map((o) => o.id), ['new', 'old']);
    });
  });

  group('labels and flags', () {
    test('countdown and late', () {
      final due = order(
        'a',
        OrderStatus.preparing,
        promised: DateTime(2030, 7, 2, 18, 42),
      );
      expect(Board.dueLabel(due, now), 'Due 6:42 PM · 12 min');
      expect(Board.isLate(due, now), isFalse);
      final late = order(
        'b',
        OrderStatus.preparing,
        promised: DateTime(2030, 7, 2, 18, 27),
      );
      expect(Board.dueLabel(late, now), 'Due 6:27 PM · 3 min late');
      expect(Board.isLate(late, now), isTrue);
    });

    test('allergy mentions are flagged from order or item notes', () {
      expect(Board.hasAllergy(order('a', OrderStatus.placed)), isFalse);
      expect(
        Board.hasAllergy(
          order('b', OrderStatus.placed, instructions: 'Peanut allergy!'),
        ),
        isTrue,
      );
      expect(
        Board.hasAllergy(
          order(
            'c',
            OrderStatus.placed,
            items: const [
              OrderItem(
                id: 'i',
                nameSnapshot: 'Pad Thai',
                unitPriceCents: 1200,
                quantity: 1,
                lineTotalCents: 1200,
                notes: 'no tree nuts please',
              ),
            ],
          ),
        ),
        isTrue,
      );
      expect(Board.mentionsAllergy('extra napkins'), isFalse);
    });

    test('next step follows status and mode', () {
      expect(Board.nextStep(order('a', OrderStatus.placed)), NextStep.accept);
      expect(Board.nextStep(order('b', OrderStatus.preparing)), NextStep.ready);
      expect(Board.nextStep(order('c', OrderStatus.ready)), NextStep.pickedUp);
      expect(
        Board.nextStep(
          order('d', OrderStatus.ready, mode: FulfillmentMode.delivery),
        ),
        NextStep.handToDriver,
      );
      expect(Board.nextStep(order('e', OrderStatus.delivered)), isNull);
    });

    test('modifier placement reads as halves', () {
      expect(
        Board.modifierLine(
          const OrderItemModifier(
            group: 'Toppings',
            name: 'Mushrooms',
            priceCents: 150,
            placement: 'left',
          ),
        ),
        'Left half: Mushrooms',
      );
    });
  });

  group('redirect', () {
    const none = AsyncData<List<Object?>>([]);
    const one = AsyncData<List<Object?>>([1]);

    test('signed out goes to sign in', () {
      expect(
        merchantRedirect(
          location: '/orders',
          signedIn: false,
          places: none,
          hasLocation: false,
        ),
        '/sign-in',
      );
    });

    test('no restaurant or no location yet goes to setup', () {
      expect(
        merchantRedirect(
          location: '/orders',
          signedIn: true,
          places: none,
          hasLocation: false,
        ),
        '/setup',
      );
      expect(
        merchantRedirect(
          location: '/menu',
          signedIn: true,
          places: one,
          hasLocation: false,
        ),
        '/setup',
      );
    });

    test('ready stores land on the board; setup stays reachable', () {
      expect(
        merchantRedirect(
          location: '/sign-in',
          signedIn: true,
          places: one,
          hasLocation: true,
        ),
        '/orders',
      );
      expect(
        merchantRedirect(
          location: '/setup',
          signedIn: true,
          places: one,
          hasLocation: true,
        ),
        isNull,
      );
    });
  });
}
