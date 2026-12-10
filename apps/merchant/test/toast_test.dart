import 'package:flutter_test/flutter_test.dart';
import 'package:merchant/features/integrations/application/toast_controller.dart';
import 'package:merchant/features/integrations/presentation/toast_page.dart';
import 'package:merchant/features/orders/domain/board.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';

void main() {
  test('restaurant GUID check', () {
    expect(guidProblem('8f0e0000-0000-4000-8000-000000000001'), isNull);
    expect(guidProblem(' 8F0E0000-0000-4000-8000-000000000001 '), isNull);
    expect(guidProblem('12345'), isNotNull);
  });

  test('config parses Toast lists for the dropdowns', () {
    final c = ToastConfig.fromJson({
      'dining': [
        {'guid': 'd1', 'name': 'Delivery'},
      ],
      'payments': [
        {'guid': 'p1', 'name': 'Prime29 App'},
      ],
    });
    expect(optionsFor(c, 'dining').single.name, 'Delivery');
    expect(optionsFor(c, 'payments').single.guid, 'p1');
    expect(optionsFor(c, 'charges'), isEmpty);
    expect(toastMappingFields.length, 10);
  });

  test('board badge follows pos_sync_status', () {
    Order order(String? s) => Order(
      id: 'o',
      shortCode: 'A7K2',
      restaurantId: 'r',
      locationId: 'l',
      mode: FulfillmentMode.pickup,
      status: OrderStatus.placed,
      createdAt: DateTime(2030),
      posSyncStatus: s,
    );
    expect(posBadge(order(null)), isNull);
    expect(posBadge(order('not_applicable')), isNull);
    expect(posBadge(order('synced'))!.ok, isTrue);
    expect(posBadge(order('failed')), (ok: false, label: 'Not in Toast'));
  });

  test('health parses failed jobs', () {
    final h = ToastHealth.fromJson({
      'pos_provider': 'toast',
      'kitchen_source': 'prime29',
      'link': {'status': 'live', 'menu_last_synced_at': '2030-01-01T12:00:00Z'},
      'failed_jobs': [
        {
          'order_id': 'o1',
          'short_code': 'A7K2',
          'kind': 'create_order',
          'status': 'dead',
          'attempts': 6,
          'error': 'HTTP 400',
        },
      ],
      'pending_jobs': 1,
      'mapped_items': 42,
    });
    expect(h.linked, isTrue);
    expect(toastStatusLabel(h.status), 'Live');
    expect(h.issues.single.dead, isTrue);
    expect(h.at('menu_last_synced_at'), isNotNull);
    expect(h.mappedItems, 42);
  });
}
