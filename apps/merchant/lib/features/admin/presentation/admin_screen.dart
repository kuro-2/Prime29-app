import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/app/export.dart';
import 'package:merchant/app/session.dart';
import 'package:merchant/features/menu/domain/menu_csv.dart';
import 'package:merchant/features/menu/presentation/section_editors.dart';
import 'package:merchant/features/support/presentation/support_page.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart';

final FutureProviderFamily<List<AdminRestaurant>, String>
adminRestaurantsProvider = FutureProvider.autoDispose
    .family<List<AdminRestaurant>, String>(
      (ref, search) async =>
          (await ref
                  .watch(adminRepositoryProvider)
                  .restaurants(search: search.isEmpty ? null : search))
              .orThrow,
    );

final FutureProviderFamily<List<AdminOrder>, String> adminOrdersProvider =
    FutureProvider.autoDispose.family<List<AdminOrder>, String>(
      (ref, search) async =>
          (await ref
                  .watch(adminRepositoryProvider)
                  .orders(search: search.isEmpty ? null : search))
              .orThrow,
    );

final FutureProvider<List<SupportTicket>> adminEscalationsProvider =
    FutureProvider.autoDispose<List<SupportTicket>>(
      (ref) async =>
          (await ref.watch(adminRepositoryProvider).escalations()).orThrow,
    );

final FutureProvider<List<ToastLocationHealth>> adminToastProvider =
    FutureProvider.autoDispose<List<ToastLocationHealth>>(
      (ref) async =>
          (await ref.watch(adminRepositoryProvider).toastOverview()).orThrow,
    );

final FutureProvider<List<FeatureFlag>> adminFlagsProvider =
    FutureProvider.autoDispose<List<FeatureFlag>>(
      (ref) async => (await ref.watch(adminRepositoryProvider).flags()).orThrow,
    );

/// Prime29 platform admin (PRD §9). The route is gated on the
/// `platform_admin` claim and every RPC re-checks it in SQL.
class AdminScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(adminRepositoryProvider).isPlatformAdmin) {
      return const Scaffold(
        body: EmptyState(
          title: 'Prime29 staff only',
          message: 'This area is for the Prime29 team.',
          icon: Prime29Icons.lock,
        ),
      );
    }
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Prime29 admin'),
          leading: IconButton(
            tooltip: 'Back to the board',
            icon: const Icon(Prime29Icons.back),
            onPressed: () => context.go('/orders'),
          ),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Restaurants'),
              Tab(text: 'Orders'),
              Tab(text: 'Escalations'),
              Tab(text: 'Toast'),
              Tab(text: 'Flags'),
            ],
          ),
        ),
        body: const SafeArea(
          top: false,
          child: TabBarView(
            children: [
              _Restaurants(),
              _Orders(),
              _Escalations(),
              _Toast(),
              _Flags(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Search extends StatelessWidget {
  const new({required this.hint, required this.onChanged});

  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.all(context.space.s4),
    child: SearchField(hint: hint, onSubmitted: onChanged),
  );
}

class _Restaurants extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_Restaurants> createState() => _RestaurantsState();
}

class _RestaurantsState extends ConsumerState<_Restaurants> {
  String _q = '';

  Future<void> _status(AdminRestaurant r, String status) async {
    final res = await ref.read(adminRepositoryProvider).setStatus(r.id, status);
    ref.invalidate(adminRestaurantsProvider);
    if (mounted) {
      showPrime29Snackbar(
        context,
        res.failureOrNull?.message ?? '${r.name} is now $status',
      );
    }
  }

  Future<void> _commission(AdminRestaurant r) async {
    final controller = TextEditingController(
      text: (r.commissionBps / 100).toStringAsFixed(1),
    );
    final pct = await showDialog<double>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
        title: Text('Commission for ${r.name}'),
        content: Prime29TextField(
          label: 'Percent of food sales',
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () =>
                Navigator.of(context)
                    .pop(double.tryParse(controller.text.trim())),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (pct == null) return;
    final res = await ref
        .read(adminRepositoryProvider)
        .setCommission(r.id, (pct * 100).round());
    ref.invalidate(adminRestaurantsProvider);
    if (mounted && res.failureOrNull != null) {
      showPrime29Snackbar(context, res.failureOrNull!.message);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      _Search(
        hint: 'Restaurant name or slug',
        onChanged: (v) => setState(() => _q = v.trim()),
      ),
      Expanded(
        child: asyncBody(
          context,
          ref.watch(adminRestaurantsProvider(_q)),
          onRetry: () => ref.invalidate(adminRestaurantsProvider),
          data: (list) => ListView(
            children: [
              for (final r in list)
                ListTile(
                  title: Text(r.name),
                  subtitle: Text(
                    [
                      r.ownerEmail ?? 'no owner',
                      '${r.locations} loc',
                      '${(r.commissionBps / 100).toStringAsFixed(1)}%',
                      '${r.orders30d} orders / 30d',
                      Money(r.gmv30dCents).format(),
                      if (!r.stripeConnected) 'Stripe not connected',
                      if (r.toastLocations > 0) 'Toast ×${r.toastLocations}',
                    ].join(' · '),
                  ),
                  trailing: PopupMenuButton<String>(
                    tooltip: 'Actions',
                    onSelected: (a) => unawaited(
                      a == 'commission' ? _commission(r) : _status(r, a),
                    ),
                    itemBuilder: (_) => [
                      if (r.status != 'live')
                        const PopupMenuItem(
                          value: 'live',
                          child: Text('Approve / go live'),
                        ),
                      if (r.status != 'suspended')
                        const PopupMenuItem(
                          value: 'suspended',
                          child: Text('Suspend'),
                        ),
                      const PopupMenuItem(
                        value: 'commission',
                        child: Text('Set commission'),
                      ),
                    ],
                    child: Prime29Tag(
                      label: r.status,
                      tone: switch (r.status) {
                        'live' => Tone.success,
                        'pending' => Tone.warning,
                        'suspended' => Tone.error,
                        _ => Tone.neutral,
                      },
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    ],
  );
}

class _Orders extends ConsumerStatefulWidget {
  const new();

  @override
  ConsumerState<_Orders> createState() => _OrdersState();
}

class _OrdersState extends ConsumerState<_Orders> {
  String _q = '';

  Future<void> _refund(AdminOrder o) async {
    final amount = TextEditingController(text: centsText(o.refundableCents));
    final reason = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog.adaptive(
        title: Text('Platform refund · #${o.shortCode}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Prime29TextField(
              label: 'Amount (up to ${Money(o.refundableCents).format()})',
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
            ),
            SizedBox(height: context.space.s3),
            Prime29TextField(label: 'Reason', controller: reason),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Refund'),
          ),
        ],
      ),
    );
    final cents = parsePriceCents(amount.text);
    final why = reason.text.trim();
    amount.dispose();
    reason.dispose();
    if (ok != true || cents == null || cents < 1) return;
    final res = await ref
        .read(merchantRepositoryProvider)
        .act(
          o.id,
          MerchantAction.refund,
          reason: why.isEmpty ? 'Platform refund' : why,
          amountCents: cents,
        );
    ref.invalidate(adminOrdersProvider);
    if (mounted) {
      showPrime29Snackbar(
        context,
        res.failureOrNull?.message ?? 'Refunded ${Money(cents).format()}',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = ref.watch(clockProvider)();
    return Column(
      children: [
        _Search(
          hint: 'Order code, restaurant, guest or email',
          onChanged: (v) => setState(() => _q = v.trim()),
        ),
        Expanded(
          child: asyncBody(
            context,
            ref.watch(adminOrdersProvider(_q)),
            onRetry: () => ref.invalidate(adminOrdersProvider),
            data: (list) => ListView(
              children: [
                for (final o in list)
                  ListTile(
                    title: Text(
                      '#${o.shortCode} · ${o.restaurantName} · '
                      '${Money(o.totalCents).format()}',
                    ),
                    subtitle: Text(
                      [
                        o.customerName ?? 'Guest',
                        o.status.replaceAll('_', ' '),
                        o.paymentStatus.replaceAll('_', ' '),
                        if (o.refundedCents > 0)
                          'refunded ${Money(o.refundedCents).format()}',
                        if (o.posSyncStatus case final p?
                            when p != 'not_applicable')
                          'Toast: $p',
                        UsFormat.dayTime(o.createdAt, now: now),
                      ].join(' · '),
                    ),
                    trailing: o.refundableCents > 0
                        ? QuietButton(
                            label: 'Refund',
                            onPressed: () => unawaited(_refund(o)),
                          )
                        : null,
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Escalations extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) => asyncBody(
    context,
    ref.watch(adminEscalationsProvider),
    onRetry: () => ref.invalidate(adminEscalationsProvider),
    data: (list) => list.isEmpty
        ? const EmptyState(
            title: 'No open escalations',
            message:
                'Restaurants escalate support requests they need help with.',
            icon: Prime29Icons.support,
          )
        : ListView(
            children: [
              for (final t in list)
                ListTile(
                  title: Text('${t.restaurantName ?? ''} · ${t.typeLabel}'),
                  subtitle: Text(
                    '${t.message}'
                    '${t.escalationNote == null ? '' : '\nNote: '}'
                    '${t.escalationNote ?? ''}',
                  ),
                  isThreeLine: t.escalationNote != null,
                  onTap: () => unawaited(
                    showPrime29Sheet<void>(
                      context,
                      builder: (_) => TicketSheet(ticket: t),
                    ),
                  ),
                ),
            ],
          ),
  );
}

class _Toast extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(clockProvider)();
    return asyncBody(
      context,
      ref.watch(adminToastProvider),
      onRetry: () => ref.invalidate(adminToastProvider),
      data: (list) => list.isEmpty
          ? const EmptyState(
              title: 'No Toast stores yet',
              message: 'Linked Toast locations show their sync health here.',
              icon: Prime29Icons.print,
            )
          : ListView(
              children: [
                for (final h in list)
                  ListTile(
                    leading: PosSyncBadge(
                      ok: !h.needsAttention,
                      label: h.needsAttention ? 'Check' : 'OK',
                    ),
                    title: Text('${h.restaurantName} · ${h.locationName}'),
                    subtitle: Text(
                      [
                        h.status,
                        if (h.deadJobs > 0) '${h.deadJobs} dead jobs',
                        if (h.failedJobs > 0) '${h.failedJobs} retrying',
                        if (h.unsyncedOrders > 0)
                          '${h.unsyncedOrders} orders not in Toast',
                        if (h.menuLastSyncedAt case final t?)
                          'menu ${UsFormat.dayTime(t, now: now)}',
                        ?h.lastError,
                      ].join(' · '),
                    ),
                  ),
              ],
            ),
    );
  }
}

class _Flags extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) => asyncBody(
    context,
    ref.watch(adminFlagsProvider),
    onRetry: () => ref.invalidate(adminFlagsProvider),
    data: (list) => ListView(
      padding: EdgeInsets.all(context.space.s4),
      children: [
        for (final f in list)
          ToggleRow(
            label: f.key,
            help: [
              ?f.description,
              if (f.payload.isNotEmpty) '${f.payload}',
            ].join(' · '),
            value: f.enabled,
            onChanged: (on) async {
              final ok =
                  f.key != 'min_app_version' ||
                  await confirmDelete(
                    context,
                    on ? 'Turn on forced updates?' : 'Turn off forced updates?',
                    'Apps below the minimum build will be asked to update.',
                  );
              if (!ok) return;
              await ref
                  .read(adminRepositoryProvider)
                  .setFlag(f.key, enabled: on);
              ref.invalidate(adminFlagsProvider);
            },
          ),
      ],
    ),
  );
}
