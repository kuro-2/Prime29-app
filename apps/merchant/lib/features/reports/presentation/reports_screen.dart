import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/export.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/reports/application/ops_providers.dart';
import 'package:merchant/features/reports/domain/ops_text.dart';
import 'package:merchant/features/reports/presentation/payouts_page.dart';
import 'package:merchant/features/settings/presentation/settings_pages.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Reports dashboard (PRD §5.10, DESIGN.md §9.3). All numbers come from
/// the report_dashboard RPC.
class ReportsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    if (!canManage(ref.watch(effectiveRoleProvider))) {
      return const ManagersOnly();
    }
    final q = ref.watch(reportRangeProvider);
    final locations = ref.watch(restaurantLocationsProvider).value ?? const [];
    final range = ref.read(reportRangeProvider.notifier);
    return ListView(
      padding: EdgeInsets.all(s.s5),
      children: [
        Wrap(
          spacing: s.s2,
          runSpacing: s.s2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            for (final p in RangePreset.values)
              Prime29Chip(
                label: p.label,
                selected: q.preset == p,
                onSelected: (_) => range.preset(p),
              ),
            if (locations.length > 1)
              DropdownButton<String?>(
                value: q.locationId,
                hint: const Text('All locations'),
                items: [
                  const DropdownMenuItem(child: Text('All locations')),
                  for (final l in locations)
                    DropdownMenuItem(value: l.id, child: Text(l.name)),
                ],
                onChanged: range.location,
              ),
            QuietButton(
              label: 'Export CSV',
              onPressed: () => unawaited(_export(context, ref)),
            ),
            QuietButton(
              label: 'Payouts',
              onPressed: () => unawaited(
                SettingsPage.push(context, 'Payouts', const PayoutsPage()),
              ),
            ),
          ],
        ),
        SizedBox(height: s.s4),
        asyncBody(
          context,
          ref.watch(dashboardProvider),
          onRetry: () => ref.invalidate(dashboardProvider),
          data: (d) => d == null
              ? const EmptyState(
                  title: 'No store selected',
                  message: 'Pick a store from the top bar.',
                  icon: Prime29Icons.store,
                )
              : _Dashboard(dashboard: d, days: q.preset.days),
        ),
      ],
    );
  }

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final (csv, error) = await ref.read(opsControllerProvider).exportOrders();
    if (!context.mounted) return;
    if (csv == null) {
      showPrime29Snackbar(context, error ?? "We couldn't export orders.");
      return;
    }
    await saveCsv(context, 'orders.csv', csv);
  }
}

class _Dashboard extends StatelessWidget {
  const new({required this.dashboard, required this.days});

  final ReportDashboard dashboard;
  final int days;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final c = dashboard.current;
    final p = dashboard.previous;
    final period = priorLabel(days);
    final metrics = <(String, String, (String, bool)?)>[
      (
        'Sales',
        Money(c.salesCents).format(),
        delta(c.salesCents, p.salesCents, period),
      ),
      ('Orders', grouped(c.orders), delta(c.orders, p.orders, period)),
      (
        'Avg order',
        Money(c.aovCents).format(),
        delta(c.aovCents, p.aovCents, period),
      ),
      (
        'Avg prep',
        c.avgPrepMinutes == null ? '—' : '${c.avgPrepMinutes!.round()} min',
        // Faster prep is better, so flip the colour.
        switch (delta(c.avgPrepMinutes ?? 0, p.avgPrepMinutes ?? 0, period)) {
          (final text, final up)? => (text, !up),
          null => null,
        },
      ),
    ];
    if (c.placed == 0 && p.placed == 0) {
      return const EmptyState(
        title: 'No orders in this range',
        message: 'Reports fill in as orders come through.',
        icon: Prime29Icons.reports,
      );
    }
    final busiest = busiestHour(dashboard.byHour);
    final hours = dashboard.byHour.where((h) => h.hour >= 6).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final columns = box.maxWidth >= 900 ? 4 : 2;
            final w = (box.maxWidth - s.s3 * (columns - 1)) / columns;
            return Wrap(
              spacing: s.s3,
              runSpacing: s.s3,
              children: [
                for (final (label, value, d) in metrics)
                  SizedBox(
                    width: w,
                    child: MetricTile(
                      label: label,
                      value: value,
                      delta: d?.$1,
                      deltaPositive: d?.$2,
                    ),
                  ),
              ],
            );
          },
        ),
        SizedBox(height: s.s4),
        LayoutBuilder(
          builder: (context, box) {
            final two = box.maxWidth >= 900;
            final cards = [
              ChartCard(
                title: 'Sales by hour',
                subtitle: busiest == null
                    ? null
                    : 'Busiest at ${hourLabel(busiest)}',
                child: ColumnChart(
                  values: [for (final h in hours) h.salesCents],
                  labels: [
                    for (final h in hours)
                      if (h.hour % 4 == 0) hourLabel(h.hour) else '',
                  ],
                  semanticLabel: busiest == null
                      ? 'No sales yet'
                      : 'Sales by hour, busiest at ${hourLabel(busiest)}',
                ),
              ),
              ChartCard(
                title: 'Top items',
                child: dashboard.topItems.isEmpty
                    ? Text('No items sold yet.', style: context.text.bodyS)
                    : RankedBars(
                        entries: [
                          for (final t in dashboard.topItems.take(6))
                            (
                              '${t.name} × ${t.quantity}',
                              t.revenueCents,
                              Money(t.revenueCents).format(),
                            ),
                        ],
                      ),
              ),
              ChartCard(
                title: 'Delivery vs pickup',
                child: SplitBar(
                  segments: [
                    ('Delivery', c.modes['delivery'] ?? 0),
                    ('Pickup', c.modes['pickup'] ?? 0),
                    ('Curbside', c.modes['curbside'] ?? 0),
                  ],
                ),
              ),
              ChartCard(
                title: 'Loyalty share',
                subtitle: 'Orders from rewards members',
                trailing: Text(
                  percent(c.loyaltyShare),
                  style: context.text.titleM,
                ),
                child: Sparkline(
                  values: [
                    for (final d in dashboard.byDay)
                      if (d.orders == 0) 0 else d.loyaltyOrders / d.orders,
                  ],
                  semanticLabel: 'Loyalty share ${percent(c.loyaltyShare)}',
                ),
              ),
            ];
            if (!two) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final card in cards)
                    Padding(
                      padding: EdgeInsets.only(bottom: s.s3),
                      child: card,
                    ),
                ],
              );
            }
            return Column(
              children: [
                for (var i = 0; i < cards.length; i += 2)
                  Padding(
                    padding: EdgeInsets.only(bottom: s.s3),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: cards[i]),
                          SizedBox(width: s.s3),
                          Expanded(child: cards[i + 1]),
                        ],
                      ),
                    ),
                  ),
              ],
            );
          },
        ),
        SizedBox(height: s.s2),
        const SectionHeader(title: 'More numbers'),
        _Line('Cancellation rate', percent(c.cancellationRate)),
        _Line(
          'New vs returning guests',
          '${c.newCustomers} new · ${c.returningCustomers} returning',
        ),
        _Line('Promo cost', Money(c.promoCostCents).format()),
        _Line('Rewards cost', Money(c.rewardCostCents).format()),
        _Line('Tips (passed to staff)', Money(c.tipsCents).format()),
        _Line('Sales tax collected', Money(c.taxCents).format()),
        _Line('Refunded', Money(c.refundedCents).format()),
        if (dashboard.loyalty case final l?) ...[
          _Line('Rewards members', grouped(l.members)),
          _Line(
            'Points outstanding (liability)',
            '${grouped(l.available)} pts · ${Money(l.valueCents).format()}',
          ),
        ],
        SizedBox(height: s.s2),
        Text(
          'Sales are food and drink after discounts, excluding tax, tips, '
          'fees and cancelled orders. Times are ${dashboard.timezone}.',
          style: context.text.bodyS.copyWith(color: context.tokens.inkMuted),
        ),
      ],
    );
  }
}

class _Line extends StatelessWidget {
  const new(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(vertical: context.space.s2),
    child: Row(
      children: [
        Expanded(child: Text(label, style: context.text.bodyM)),
        SizedBox(width: context.space.s3),
        Flexible(
          child: Text(
            value,
            style: context.text.label,
            textAlign: TextAlign.end,
          ),
        ),
      ],
    ),
  );
}

/// Shown on back-office pages staff can't open.
class ManagersOnly extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.all(context.space.s5),
    child: const EmptyState(
      title: 'Managers only',
      message: 'Ask a manager or owner to open this.',
      icon: Prime29Icons.lock,
    ),
  );
}
