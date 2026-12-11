import 'package:csv/csv.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';

// ------------------------------------------------------------ numbers

/// "1,240".
String grouped(int n) {
  final digits = n.abs().toString();
  final out = StringBuffer(n < 0 ? '-' : '');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return out.toString();
}

/// "42%" (null → "—").
String percent(double? share) =>
    share == null ? '—' : '${(share * 100).round()}%';

/// Change vs the previous period, e.g. ("+12% vs prior 7 days", true).
/// Null when there's nothing to compare against.
(String, bool)? delta(num current, num previous, String period) {
  if (previous == 0) return null;
  final change = (current - previous) / previous;
  final pct = (change * 100).round();
  if (pct == 0) return ('Same as $period', true);
  return ('${pct > 0 ? '+' : ''}$pct% vs $period', pct > 0);
}

// ------------------------------------------------------------ ranges

enum RangePreset {
  today('Today'),
  week('7 days'),
  month('30 days'),
  quarter('90 days');

  new(this.label);
  final String label;

  int get days => switch (this) {
    today => 1,
    week => 7,
    month => 30,
    quarter => 90,
  };
}

/// Inclusive local dates for a preset ending today.
({DateTime from, DateTime to}) rangeFor(RangePreset p, DateTime now) {
  final to = DateTime(now.year, now.month, now.day);
  return (from: to.subtract(Duration(days: p.days - 1)), to: to);
}

/// "the prior 7 days" / "yesterday".
String priorLabel(int days) => days == 1 ? 'yesterday' : 'prior $days days';

/// "6 PM", "11 AM".
String hourLabel(int h) {
  final hour12 = h % 12 == 0 ? 12 : h % 12;
  return '$hour12 ${h < 12 ? 'AM' : 'PM'}';
}

/// Busiest hour by sales, or null.
int? busiestHour(List<HourBucket> hours) {
  HourBucket? best;
  for (final h in hours) {
    if (h.salesCents > 0 && (best == null || h.salesCents > best.salesCents)) {
      best = h;
    }
  }
  return best?.hour;
}

// ------------------------------------------------------------ CSV

String _dateTime(DateTime? t) => t == null ? '' : t.toLocal().toIso8601String();
String _dollars(int cents) => (cents / 100).toStringAsFixed(2);

/// Customers export (PRD §5.8): marketing opt-ins are flagged so only
/// opted-in contacts are used for marketing (CAN-SPAM / TCPA).
String customersCsv(List<CustomerSummary> rows) =>
    Csv(lineDelimiter: '\n').encode([
      [
        'name',
        'email',
        'phone',
        'orders',
        'lifetime_spend',
        'last_order',
        'tier',
        'points',
        'email_marketing_opt_in',
        'sms_marketing_opt_in',
      ],
      for (final c in rows)
        [
          c.name ?? '',
          c.email ?? '',
          c.phone ?? '',
          c.ordersCount,
          _dollars(c.lifetimeCents),
          _dateTime(c.lastOrderAt),
          c.tier ?? '',
          c.points,
          if (c.marketingEmail) 'yes' else 'no',
          if (c.marketingSms) 'yes' else 'no',
        ],
    ]);

const _orderColumns = [
  'short_code',
  'placed_at',
  'location_name',
  'mode',
  'status',
  'subtotal_cents',
  'discount_cents',
  'delivery_fee_cents',
  'service_fee_cents',
  'other_fees_cents',
  'tax_cents',
  'tip_cents',
  'total_cents',
  'refunded_cents',
  'loyalty_member',
  'promo_code',
];

/// Orders export for the report range; cents become dollars.
String ordersCsv(List<Map<String, dynamic>> rows) =>
    Csv(lineDelimiter: '\n').encode([
      [for (final c in _orderColumns) c.replaceAll('_cents', '')],
      for (final r in rows)
        [
          for (final c in _orderColumns)
            if (c.endsWith('_cents'))
              _dollars((r[c] as num? ?? 0).toInt())
            else if (r[c] == true)
              'yes'
            else if (r[c] == false)
              'no'
            else
              '${r[c] ?? ''}',
        ],
    ]);

// ------------------------------------------------------------ audit

/// One line for the activity log (DESIGN.md → Voice).
String auditLine(AuditEntry e) {
  final a = e.after ?? const <String, dynamic>{};
  final b = e.before ?? const <String, dynamic>{};
  String money(Object? v) => Money((v as num? ?? 0).toInt()).format();
  return switch (e.action) {
    'order.refund' =>
      'Refunded ${money(a['amount_cents'])}'
          '${a['reason'] == null ? '' : ' — ${a['reason']}'}',
    'order.reject' => 'Rejected an order — ${a['reason'] ?? ''}',
    'order.cancel' => 'Cancelled an order — ${a['reason'] ?? ''}',
    'price.change' =>
      '${a['name'] ?? 'Price'}: ${money(b['price_cents'])} → '
          '${money(a['price_cents'])}',
    'loyalty.adjust' =>
      '${(a['points'] as num? ?? 0) >= 0 ? 'Added' : 'Removed'} '
          '${grouped((a['points'] as num? ?? 0).abs().toInt())} points'
          '${a['reason'] == null ? '' : ' — ${a['reason']}'}',
    'loyalty.flagged' => 'Rewards paused for unusual activity',
    'loyalty.unflag' => 'Rewards resumed',
    'loyalty.template' => 'Loyalty program reset from a template',
    'staff.invite' => 'Invited ${a['email']} as ${a['role']}',
    'staff.join' => 'Joined the team as ${a['role']}',
    'staff.update' =>
      a['active'] == false
          ? 'Deactivated a team member'
          : 'Changed a team member to ${a['role']}',
    'staff.pin' => 'Set a team member’s PIN',
    'ticket.resolve' => 'Resolved a support request',
    'ticket.escalate' => 'Escalated a support request to Prime29',
    'admin.commission' =>
      'Commission set to '
          '${((a['commission_bps'] as num? ?? 0) / 100).toStringAsFixed(1)}%',
    _ => e.action.replaceAll('.', ' · ').replaceAll('_', ' '),
  };
}

/// Filters for the activity log: (label, action prefix).
const auditFilters = <(String, String?)>[
  ('Everything', null),
  ('Refunds', 'order.'),
  ('Prices', 'price.'),
  ('Points', 'loyalty.'),
  ('Team', 'staff.'),
  ('Support', 'ticket.'),
];
