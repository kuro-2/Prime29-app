import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:merchant/features/orders/application/board_providers.dart';
import 'package:merchant/features/orders/domain/board.dart';
import 'package:merchant/features/orders/presentation/order_detail.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// Live orders board (PRD §5.3, DESIGN §9.1).
///
/// ≥ 720 wide: New / Preparing / Ready columns; ≥ 1100 adds the detail
/// panel on the right. Phones get one lane at a time.
class BoardScreen extends ConsumerWidget {
  const new({super.key});

  static const columnsBreakpoint = 720.0;
  static const panelBreakpoint = 1100.0;
  static const panelWidth = 420.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lanes = ref.watch(boardLanesProvider);
    return switch (lanes) {
      AsyncData(:final value) => LayoutBuilder(
        builder: (context, box) => box.maxWidth >= columnsBreakpoint
            ? _Columns(lanes: value, withPanel: box.maxWidth >= panelBreakpoint)
            : _PhoneBoard(lanes: value),
      ),
      AsyncError() => EmptyState(
        icon: Prime29Icons.warning,
        title: "We couldn't load orders",
        message:
            'Check the connection. New orders still reach the kitchen '
            'by push.',
        actionLabel: 'Try again',
        onAction: () => ref.invalidate(boardOrdersProvider),
      ),
      _ => const Center(child: CircularProgressIndicator.adaptive()),
    };
  }
}

/// Opens an order: side panel when there's room, otherwise a page.
void openOrder(
  BuildContext context,
  WidgetRef ref,
  String id, {
  required bool panel,
}) {
  ref.read(selectedOrderIdProvider.notifier).select(id);
  if (panel) return;
  Navigator.of(context)
      .push(MaterialPageRoute<void>(builder: (_) => _OrderPage(orderId: id)));
}

class _Columns extends ConsumerWidget {
  const new({required this.lanes, required this.withPanel});

  final Map<BoardLane, List<Order>> lanes;
  final bool withPanel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final selectedId = ref.watch(selectedOrderIdProvider);
    final selected = selectedId == null
        ? null
        : [for (final l in lanes.values) ...l]
              .where((o) => o.id == selectedId)
              .firstOrNull;

    Widget column(BoardLane lane, BoardStatus status, String empty) => Expanded(
      child: OrderBoardColumn(
        status: status,
        count: lanes[lane]!.length,
        emptyLabel: empty,
        children: [
          for (final o in lanes[lane]!)
            TicketFor(
              order: o,
              selected: o.id == selectedId,
              onTap: () => openOrder(context, ref, o.id, panel: withPanel),
            ),
        ],
      ),
    );

    return Column(
      children: [
        _BoardToolbar(lanes: lanes, panel: withPanel),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(width: s.s4),
              column(BoardLane.fresh, BoardStatus.newOrder, 'No new orders'),
              SizedBox(width: s.s3),
              column(
                BoardLane.preparing,
                BoardStatus.preparing,
                'Nothing cooking',
              ),
              SizedBox(width: s.s3),
              column(BoardLane.ready, BoardStatus.ready, 'Nothing waiting'),
              SizedBox(width: s.s4),
              if (withPanel && selected != null)
                SizedBox(
                  width: BoardScreen.panelWidth,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border(
                        left: BorderSide(color: context.tokens.line),
                      ),
                    ),
                    child: OrderDetailView(
                      key: ValueKey(selected.id),
                      order: selected,
                      onClose: () => ref
                          .read(selectedOrderIdProvider.notifier)
                          .select(null),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

/// "Later" tray chip and the Completed drawer button.
class _BoardToolbar extends ConsumerWidget {
  const new({required this.lanes, required this.panel});

  final Map<BoardLane, List<Order>> lanes;
  final bool panel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = context.space;
    final later = lanes[BoardLane.later]!;
    final done = lanes[BoardLane.completed]!;
    return Padding(
      padding: EdgeInsets.fromLTRB(s.s4, s.s3, s.s4, s.s3),
      child: Row(
        children: [
          Prime29Chip(
            label: later.isEmpty
                ? 'No scheduled orders'
                : '${later.length} scheduled',
            icon: Prime29Icons.calendar,
            selected: false,
            onSelected: later.isEmpty
                ? (_) {}
                : (_) => unawaited(
                    _showList(context, ref, 'Later', later, panel: panel),
                  ),
          ),
          const Spacer(),
          QuietButton(
            label: 'Completed · ${done.length}',
            onPressed: () => unawaited(
              _showList(context, ref, 'Completed today', done, panel: panel),
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _showList(
  BuildContext context,
  WidgetRef ref,
  String title,
  List<Order> orders, {
  required bool panel,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (sheet) => DraggableScrollableSheet(
    expand: false,
    initialChildSize: 0.7,
    builder: (_, controller) => ListView(
      controller: controller,
      padding: EdgeInsets.all(context.space.s4),
      children: [
        Text(title, style: context.text.titleL),
        SizedBox(height: context.space.s3),
        for (final o in orders)
          Padding(
            padding: EdgeInsets.only(bottom: context.space.s3),
            child: TicketFor(
              order: o,
              onTap: () {
                Navigator.pop(sheet);
                openOrder(context, ref, o.id, panel: panel);
              },
            ),
          ),
      ],
    ),
  ),
);

/// Phone layout: one lane at a time.
class _PhoneBoard extends ConsumerStatefulWidget {
  const new({required this.lanes});

  final Map<BoardLane, List<Order>> lanes;

  @override
  ConsumerState<_PhoneBoard> createState() => _PhoneBoardState();
}

class _PhoneBoardState extends ConsumerState<_PhoneBoard> {
  BoardLane _lane = BoardLane.fresh;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final list = widget.lanes[_lane]!;
    String n(BoardLane l) => '${widget.lanes[l]!.length}';
    return Column(
      children: [
        Padding(
          padding: EdgeInsets.all(s.s4),
          child: SegmentedSwitch<BoardLane>(
            value: _lane,
            onChanged: (v) => setState(() => _lane = v),
            options: [
              SegmentOption(
                value: BoardLane.fresh,
                label: 'New ${n(BoardLane.fresh)}',
              ),
              SegmentOption(
                value: BoardLane.preparing,
                label: 'Prep ${n(BoardLane.preparing)}',
              ),
              SegmentOption(
                value: BoardLane.ready,
                label: 'Ready ${n(BoardLane.ready)}',
              ),
              SegmentOption(
                value: BoardLane.later,
                label: 'Later ${n(BoardLane.later)}',
              ),
              const SegmentOption(value: BoardLane.completed, label: 'Done'),
            ],
          ),
        ),
        Expanded(
          child: list.isEmpty
              ? const EmptyState(
                  icon: Prime29Icons.orders,
                  title: 'All clear',
                  message: 'New orders appear here with a chime.',
                )
              : ListView.separated(
                  padding: EdgeInsets.fromLTRB(s.s4, 0, s.s4, s.s8),
                  itemCount: list.length,
                  separatorBuilder: (_, _) => SizedBox(height: s.s3),
                  itemBuilder: (context, i) => TicketFor(
                    order: list[i],
                    onTap: () =>
                        openOrder(context, ref, list[i].id, panel: false),
                  ),
                ),
        ),
      ],
    );
  }
}

/// An [OrderTicketCard] for an order, with live countdown, alert state and
/// its one next-step button (Accept → Start cooking → Mark ready → Handed
/// over).
class TicketFor extends ConsumerStatefulWidget {
  const new({
    required this.order,
    required this.onTap,
    this.selected = false,
    super.key,
  });

  final Order order;
  final VoidCallback onTap;
  final bool selected;

  @override
  ConsumerState<TicketFor> createState() => _TicketForState();
}

class _TicketForState extends ConsumerState<TicketFor> {
  bool _busy = false;

  /// Minutes on the ticket before the age pill turns magenta.
  static const _alertMinutes = 10;

  Future<void> _next(NextStep step) async {
    final order = widget.order;
    final store = ref.read(storeStateProvider).value;
    setState(() => _busy = true);
    Prime29Haptics.medium();
    ref.read(acknowledgedProvider.notifier).ack(order.id);
    final error = await ref
        .read(boardActionsProvider)
        .next(
          order,
          step,
          prepMinutes: step == NextStep.accept
              ? (store?.defaultPrepMinutes ?? 20) +
                    (store?.busyExtraMinutes ?? 0)
              : null,
        );
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final now = ref.watch(boardNowProvider).value ?? DateTime.now();
    final unacked = ref
        .watch(unacknowledgedProvider)
        .any((o) => o.id == order.id);
    final step = order.status.isActive ? Board.nextStep(order) : null;
    final age = now.difference(order.createdAt).inMinutes.clamp(0, 999);
    return OrderTicketCard(
      code: '#${order.shortCode}',
      customerName: Board.customerFirstName(order),
      modeLabel: order.arrivedAt != null && order.status.isActive
          ? 'Here · ${Board.modeLabel(order.mode)}'
          : Board.modeLabel(order.mode),
      modeIcon: modeIcon(order.mode),
      itemCount: Board.itemCount(order),
      total: Money(order.totalCents).format(),
      dueLabel: Board.dueLabel(order, now),
      late: Board.isLate(order, now),
      unacknowledged: unacked,
      hasNotes: Board.hasNotes(order),
      hasAllergy: Board.hasAllergy(order),
      isMember: order.loyaltyAccountId != null,
      posBadge: switch (posBadge(order)) {
        (:final ok, :final label) => PosSyncBadge(ok: ok, label: label),
        null => null,
      },
      items: [for (final i in order.orderItems) (i.quantity, i.nameSnapshot)],
      ageLabel: order.status.isActive ? '$age min' : null,
      ageAlert:
          order.status.isActive &&
          order.status != OrderStatus.ready &&
          age > _alertMinutes,
      actionLabel: switch (step) {
        null => null,
        NextStep.pickedUp => 'Handed over',
        NextStep.start => 'Start cooking',
        final s => s.label,
      },
      actionSuccess: order.status == OrderStatus.ready,
      actionBusy: _busy,
      onAction: step == null ? null : () => unawaited(_next(step)),
      selected: widget.selected,
      onTap: widget.onTap,
    );
  }
}

/// Full-screen order detail on narrow layouts, kept live.
class _OrderPage extends ConsumerWidget {
  const new({required this.orderId});

  final String orderId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final order = ref
        .watch(boardOrdersProvider)
        .value
        ?.where((o) => o.id == orderId)
        .firstOrNull;
    return Scaffold(
      appBar: AppBar(
        title: Text(order == null ? 'Order' : '#${order.shortCode}'),
      ),
      body: order == null
          ? const Center(child: CircularProgressIndicator.adaptive())
          : OrderDetailView(order: order),
    );
  }
}
