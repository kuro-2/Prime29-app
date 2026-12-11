import 'package:flutter_test/flutter_test.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';

void main() {
  test('report dashboard parses periods, buckets and rates', () {
    final d = ReportDashboard.fromJson({
      'timezone': 'America/Chicago',
      'current': {
        'sales_cents': 2000,
        'orders': 4,
        'placed': 5,
        'cancelled': 1,
        'loyalty_orders': 1,
        'new_customers': 1,
        'returning_customers': 3,
        'avg_prep_minutes': 12.5,
        'modes': {'delivery': 1, 'pickup': 3, 'curbside': 0},
      },
      'previous': <String, dynamic>{},
      'by_hour': [
        {'hour': 18, 'orders': 2, 'sales_cents': 1500},
      ],
      'by_day': [
        {'day': '2026-12-11', 'orders': 4, 'sales_cents': 2000},
      ],
      'top_items': [
        {'name': 'Pepperoni', 'quantity': 3, 'revenue_cents': 4500},
      ],
    });
    expect(d.timezone, 'America/Chicago');
    expect(d.current.cancellationRate, 0.2);
    expect(d.current.loyaltyShare, 0.25);
    expect(d.current.newShare, 0.25);
    expect(d.current.avgPrepMinutes, 12.5);
    expect(d.previous.cancellationRate, isNull);
    expect(d.byHour.single.hour, 18);
    expect(d.byDay.single.day, DateTime(2026, 12, 11));
    expect(d.topItems.single.name, 'Pepperoni');
    expect(d.loyalty, isNull);
  });

  test('ticket refundable respects payment status', () {
    SupportTicket t(String status) => SupportTicket.fromRow({
      'id': 't',
      'user_id': 'u',
      'type': 'missing_item',
      'message': 'm',
      'status': 'open',
      'created_at': '2026-12-11T12:00:00Z',
      'order_total_cents': 2430,
      'order_refunded_cents': 400,
      'payment_status': status,
    });
    expect(t('partially_refunded').refundableCents, 2030);
    expect(t('pay_at_store').refundableCents, 0);
    expect(t('succeeded').typeLabel, 'Missing item');
  });

  test('staff and customer rows', () {
    final m = StaffMember.fromRow({
      'member_id': 'm',
      'user_id': 'u',
      'role': 'manager',
      'email': 'a@b.co',
      'has_pin': true,
    });
    expect(m.role, MemberRole.manager);
    expect(m.label, 'a@b.co');
    expect(m.locationIds, isNull);
    final c = CustomerDetail.fromJson({
      'user_id': 'u',
      'name': ' ',
      'phone': '2015550142',
      'account': {'id': 'a', 'available': 250, 'tier': 'Silver'},
      'ledger': [
        {
          'id': 'l',
          'type': 'adjust',
          'points': 50,
          'status': 'available',
          'created_at': '2026-12-11T12:00:00Z',
        },
      ],
      'tickets': [
        {
          'id': 't',
          'type': 'late',
          'message': 'm',
          'status': 'resolved',
          'created_at': '2026-12-11T12:00:00Z',
        },
      ],
    });
    expect(c.label, '2015550142');
    expect(c.points, 250);
    expect(c.ledger.single.visible, isTrue);
    expect(c.tickets.single.status, TicketStatus.resolved);
  });

  test('review summary share', () {
    final s = ReviewSummary.fromJson({
      'count': 3,
      'average': 4.33,
      'by_star': {'5': 2, '3': 1},
      'thumbs_up': 1,
      'thumbs_total': 2,
    });
    expect(s.byStar[5], 2);
    expect(s.thumbsShare, 0.5);
  });

  test('toast health needs attention', () {
    final h = ToastLocationHealth.fromRow({
      'location_id': 'l',
      'restaurant_name': 'R',
      'location_name': 'L',
      'status': 'live',
      'dead_jobs': 1,
    });
    expect(h.needsAttention, isTrue);
  });
}
