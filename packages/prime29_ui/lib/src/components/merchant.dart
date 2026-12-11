import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/components/buttons.dart';
import 'package:prime29_ui/src/components/feedback.dart';
import 'package:prime29_ui/src/components/food_art.dart';
import 'package:prime29_ui/src/components/food_image.dart';
import 'package:prime29_ui/src/icons/prime29_icons.dart';
import 'package:prime29_ui/src/motion/celebration.dart';
import 'package:prime29_ui/src/motion/press_scale.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';
import 'package:prime29_ui/src/tokens/motion.dart';

/// Merchant order states as shown on the board (DESIGN.md §1.4).
enum BoardStatus { newOrder, preparing, ready, completed, late, scheduled }

/// Colour + icon + label for each board state — never colour alone.
({Color color, Color tint, IconData icon, String label}) boardStyle(
  BuildContext context,
  BoardStatus status,
) {
  final c = context.tokens;
  return switch (status) {
    BoardStatus.newOrder => (
      color: c.tomato,
      tint: c.tomatoTint,
      icon: Prime29Icons.bell,
      label: 'New',
    ),
    BoardStatus.preparing => (
      color: c.accent,
      tint: c.blush,
      icon: Prime29Icons.cooking,
      label: 'Cooking',
    ),
    BoardStatus.ready => (
      color: c.basil,
      tint: c.basilTint,
      icon: Prime29Icons.checkCircle,
      label: 'Ready',
    ),
    BoardStatus.completed => (
      color: c.inkMuted,
      tint: c.surfaceSunken,
      icon: Prime29Icons.check,
      label: 'Completed',
    ),
    BoardStatus.late => (
      color: c.chili,
      tint: c.chiliTint,
      icon: Prime29Icons.warning,
      label: 'Late',
    ),
    BoardStatus.scheduled => (
      color: c.sky,
      tint: c.skyTint,
      icon: Prime29Icons.calendar,
      label: 'Scheduled',
    ),
  };
}

/// Small pill: icon + label on a tint.
class StatusPill extends StatelessWidget {
  const new({
    required this.label,
    required this.icon,
    required this.color,
    required this.tint,
    super.key,
  });

  /// Convenience for board states.
  factory board(BuildContext context, BoardStatus status, {String? label}) {
    final st = boardStyle(context, status);
    return StatusPill(
      label: label ?? st.label,
      icon: st.icon,
      color: st.color,
      tint: st.tint,
    );
  }

  final String label;
  final IconData icon;
  final Color color;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.space.s2,
        vertical: context.space.s1,
      ),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: context.radius.rFull,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          SizedBox(width: context.space.s1),
          Text(
            label,
            style: context.text.labelS.copyWith(color: context.tokens.ink),
          ),
        ],
      ),
    );
  }
}

/// Kitchen ticket (design "OutletOrders"): big order number, age pill
/// (magenta once [ageAlert]), first name, mode pill, item rows with food
/// art, due line and one full-width action. New tickets show a 2 px
/// magenta pulse ring until acknowledged.
class OrderTicketCard extends StatelessWidget {
  const new({
    required this.code,
    required this.customerName,
    required this.modeLabel,
    required this.modeIcon,
    required this.itemCount,
    required this.total,
    required this.dueLabel,
    required this.onTap,
    this.late = false,
    this.unacknowledged = false,
    this.hasNotes = false,
    this.hasAllergy = false,
    this.isMember = false,
    this.posBadge,
    this.selected = false,
    this.items = const [],
    this.ageLabel,
    this.ageAlert = false,
    this.actionLabel,
    this.onAction,
    this.actionSuccess = false,
    this.actionBusy = false,
    super.key,
  });

  /// (quantity, name) rows; the first few are listed on the ticket.
  final List<(int, String)> items;

  /// "6 min" since the order came in.
  final String? ageLabel;

  /// Over the kitchen's target time: the age pill turns magenta.
  final bool ageAlert;

  /// The one next step ("Accept", "Mark ready", "Handed over").
  final String? actionLabel;
  final VoidCallback? onAction;

  /// Ready column: the action is success green.
  final bool actionSuccess;
  final bool actionBusy;

  /// "#A7K2"
  final String code;
  final String customerName;
  final String modeLabel;
  final IconData modeIcon;
  final int itemCount;
  final String total;

  /// "Due 7:42 PM · 12 min" or "Late 4 min".
  final String dueLabel;
  final bool late;
  final bool unacknowledged;
  final bool hasNotes;
  final bool hasAllergy;
  final bool isMember;

  /// e.g. a Toast ✓ / ⚠ badge.
  final Widget? posBadge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    final shown = items.take(4).toList();
    final card = Material(
      color: c.surface,
      shadowColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: context.radius.rM,
        side: BorderSide(
          color: unacknowledged
              ? c.magenta
              : late
              ? c.chili
              : selected
              ? c.ink
              : c.line,
          width: unacknowledged || late || selected ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(s.s3),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      code,
                      style: context.text.displayS.copyWith(
                        fontSize: 24,
                        height: 28 / 24,
                      ),
                    ),
                  ),
                  ?posBadge,
                  if (ageLabel != null) ...[
                    SizedBox(width: s.s2),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: s.s2,
                        vertical: 2,
                      ),
                      decoration: ShapeDecoration(
                        color: ageAlert ? c.magenta : c.blush,
                        shape: const StadiumBorder(),
                      ),
                      child: Text(
                        ageLabel!,
                        style: context.text.labelS.copyWith(
                          color: ageAlert ? c.onMagenta : c.ink,
                          fontFeatures: context.text.price.fontFeatures,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              Row(
                children: [
                  Flexible(
                    child: Text(
                      customerName,
                      style: context.text.titleS,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isMember) ...[
                    SizedBox(width: s.s1),
                    Icon(Prime29Icons.crown, size: 14, color: c.accent),
                  ],
                  SizedBox(width: s.s2),
                  StatusPill(
                    label: modeLabel,
                    icon: modeIcon,
                    color: c.ink,
                    tint: c.blush,
                  ),
                ],
              ),
              if (shown.isNotEmpty) ...[
                SizedBox(height: s.s2),
                for (final (qty, name) in shown)
                  Padding(
                    padding: EdgeInsets.only(bottom: s.s1),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: c.blush,
                            borderRadius: context.radius.rXs,
                          ),
                          alignment: Alignment.center,
                          child: FoodArt(foodKindFor(name), size: 24),
                        ),
                        SizedBox(width: s.s2),
                        Text('$qty×', style: context.text.label),
                        SizedBox(width: s.s1),
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.text.bodyM,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (items.length > shown.length)
                  Text(
                    '+ ${items.length - shown.length} more',
                    style: context.text.bodyS.copyWith(color: c.inkMuted),
                  ),
              ],
              SizedBox(height: s.s1),
              Wrap(
                spacing: s.s2,
                runSpacing: s.s1,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Icon(
                    late ? Prime29Icons.warning : Prime29Icons.clock,
                    size: 14,
                    color: late ? c.chili : c.inkMuted,
                  ),
                  Text(
                    dueLabel,
                    style: context.text.labelS.copyWith(
                      color: late ? c.chili : c.inkMuted,
                      fontFeatures: context.text.price.fontFeatures,
                    ),
                  ),
                  Text(
                    '$itemCount item${itemCount == 1 ? '' : 's'} · $total',
                    style: context.text.bodyS.copyWith(
                      color: c.inkMuted,
                      fontFeatures: context.text.price.fontFeatures,
                    ),
                  ),
                  if (hasNotes)
                    Semantics(
                      label: 'Has notes',
                      child: Icon(Prime29Icons.note, size: 16, color: c.ink),
                    ),
                  if (hasAllergy)
                    Semantics(
                      label: 'Allergy noted',
                      child: Icon(
                        Prime29Icons.allergen,
                        size: 16,
                        color: c.chili,
                      ),
                    ),
                ],
              ),
              if (actionLabel != null) ...[
                SizedBox(height: s.s3),
                FilledButton(
                  onPressed: actionBusy ? null : onAction,
                  style: FilledButton.styleFrom(
                    minimumSize: Size.fromHeight(s.touchTarget),
                    backgroundColor: actionSuccess ? c.success : c.magenta,
                    foregroundColor: actionSuccess ? c.onSuccess : c.onMagenta,
                  ),
                  child: actionBusy
                      ? SizedBox.square(
                          dimension: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: c.inkMuted,
                          ),
                        )
                      : Text(actionLabel!),
                ),
              ],
            ],
          ),
        ),
      ),
    );
    return Semantics(
      button: true,
      label:
          'Order $code, $customerName, $modeLabel, $itemCount items, '
          '$total, $dueLabel${unacknowledged ? ', new' : ''}',
      excludeSemantics: true,
      child: unacknowledged ? Breathing(child: card) : card,
    );
  }
}

/// A board column: header with status pill and count, then tickets.
class OrderBoardColumn extends StatelessWidget {
  const new({
    required this.status,
    required this.count,
    required this.children,
    this.emptyLabel = 'Nothing here',
    super.key,
  });

  final BoardStatus status;
  final int count;
  final List<Widget> children;
  final String emptyLabel;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    final st = boardStyle(context, status);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.blush,
        borderRadius: context.radius.rM,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.all(s.s3),
            child: Semantics(
              header: true,
              child: Row(
                children: [
                  Icon(st.icon, size: 18, color: st.color),
                  SizedBox(width: s.s2),
                  Flexible(
                    child: Text(
                      '${st.label} ($count)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.titleM,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: children.isEmpty
                ? Center(
                    child: Text(
                      emptyLabel,
                      style: context.text.bodyS.copyWith(color: c.inkSubtle),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(s.s3, 0, s.s3, s.s3),
                    itemCount: children.length,
                    separatorBuilder: (_, _) => SizedBox(height: s.s3),
                    itemBuilder: (_, i) => children[i],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Big prep-time chips: 10/15/20/30/45 min (64 h for kitchen use).
class PrepTimePicker extends StatelessWidget {
  const new({
    required this.value,
    required this.onChanged,
    this.options = const [10, 15, 20, 30, 45],
    super.key,
  });

  final int value;
  final ValueChanged<int> onChanged;
  final List<int> options;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return Wrap(
      spacing: s.s2,
      runSpacing: s.s2,
      children: [
        for (final m in options)
          Semantics(
            selected: m == value,
            button: true,
            label: '$m minutes',
            excludeSemantics: true,
            child: PressScale(
              child: Material(
                color: m == value ? c.tomatoTint : c.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: context.radius.rM,
                  side: BorderSide(
                    color: m == value ? c.tomato : c.lineStrong,
                    width: m == value ? 2 : 1,
                  ),
                ),
                child: InkWell(
                  borderRadius: context.radius.rM,
                  onTap: () {
                    Prime29Haptics.selection();
                    onChanged(m);
                  },
                  child: SizedBox(
                    width: 88,
                    height: s.merchantAction,
                    child: Center(
                      child: Text('$m min', style: context.text.titleM),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Full-width new-order banner when the board is not visible:
/// "New order #A7K2 · Pickup · $32.18 — View".
class NewOrderAlertOverlay extends StatelessWidget {
  const new({required this.message, required this.onView, super.key});

  final String message;
  final VoidCallback onView;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return Semantics(
      liveRegion: true,
      child: Material(
        color: c.tomato,
        child: SafeArea(
          bottom: false,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: s.s5, vertical: s.s3),
            child: Row(
              children: [
                Breathing(child: Icon(Prime29Icons.bell, color: c.onTomato)),
                SizedBox(width: s.s3),
                Expanded(
                  child: Text(
                    message,
                    style: context.text.titleS.copyWith(color: c.onTomato),
                  ),
                ),
                TextButton(
                  onPressed: onView,
                  style: TextButton.styleFrom(foregroundColor: c.onTomato),
                  child: const Text('View'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Report metric: number in Baloo 2, label, delta vs previous period.
class MetricTile extends StatelessWidget {
  const new({
    required this.label,
    required this.value,
    this.delta,
    this.deltaPositive,
    super.key,
  });

  final String label;
  final String value;

  /// "+12% vs last week"
  final String? delta;
  final bool? deltaPositive;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    final deltaColor = deltaPositive == null
        ? c.inkMuted
        : deltaPositive!
        ? c.basil
        : c.chili;
    return Card(
      child: Padding(
        padding: EdgeInsets.all(s.s4),
        child: Semantics(
          label: '$label, $value${delta == null ? '' : ', $delta'}',
          excludeSemantics: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: context.text.bodyS.copyWith(color: c.inkMuted),
              ),
              SizedBox(height: s.s2),
              Text(
                value,
                style: context.text.displayS.copyWith(
                  fontFeatures: context.text.price.fontFeatures,
                ),
              ),
              if (delta != null) ...[
                SizedBox(height: s.s1),
                Row(
                  children: [
                    if (deltaPositive != null)
                      Icon(
                        deltaPositive!
                            ? Prime29Icons.chevronRight
                            : Prime29Icons.chevronDown,
                        size: 14,
                        color: deltaColor,
                      ),
                    Flexible(
                      child: Text(
                        delta!,
                        style: context.text.labelS.copyWith(color: deltaColor),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One destination in [SideNav].
class NavDestination {
  const new({required this.label, required this.icon, this.badge});

  final String label;
  final IconData icon;
  final int? badge;
}

/// Collapsible left navigation (tablet/web).
class SideNav extends StatelessWidget {
  const new({
    required this.destinations,
    required this.selectedIndex,
    required this.onSelected,
    this.collapsed = false,
    this.header,
    this.footer,
    super.key,
  });

  final List<NavDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final bool collapsed;
  final Widget? header;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return AnimatedContainer(
      duration: context.motion.base.duration,
      curve: context.motion.base.curve,
      width: collapsed ? 80 : 240,
      decoration: BoxDecoration(
        color: c.surface,
        border: Border(right: BorderSide(color: c.line)),
      ),
      child: SafeArea(
        right: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ?header,
            SizedBox(height: s.s2),
            for (var i = 0; i < destinations.length; i++)
              Padding(
                padding: EdgeInsets.symmetric(horizontal: s.s3, vertical: 2),
                child: Semantics(
                  selected: i == selectedIndex,
                  button: true,
                  label: destinations[i].label,
                  excludeSemantics: true,
                  child: Material(
                    color: i == selectedIndex
                        ? c.tomatoTint
                        : Colors.transparent,
                    borderRadius: context.radius.rS,
                    child: InkWell(
                      borderRadius: context.radius.rS,
                      onTap: () => onSelected(i),
                      child: SizedBox(
                        height: s.touchTarget,
                        child: Row(
                          mainAxisAlignment: collapsed
                              ? MainAxisAlignment.center
                              : MainAxisAlignment.start,
                          children: [
                            if (!collapsed) SizedBox(width: s.s3),
                            Icon(
                              destinations[i].icon,
                              size: 22,
                              color: i == selectedIndex ? c.tomato : c.inkMuted,
                            ),
                            if (!collapsed) ...[
                              SizedBox(width: s.s3),
                              Expanded(
                                child: Text(
                                  destinations[i].label,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.label.copyWith(
                                    color: i == selectedIndex
                                        ? c.ink
                                        : c.inkMuted,
                                  ),
                                ),
                              ),
                              if (destinations[i].badge != null &&
                                  destinations[i].badge! > 0) ...[
                                Prime29Badge(count: destinations[i].badge!),
                                SizedBox(width: s.s3),
                              ],
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            const Spacer(),
            ?footer,
          ],
        ),
      ),
    );
  }
}

/// A sortable column in [Prime29DataTable].
class DataColumnSpec {
  const new({required this.label, this.numeric = false, this.flex = 1});

  final String label;
  final bool numeric;
  final int flex;
}

/// Sortable table with a sticky header and row hover on web.
class Prime29DataTable extends StatefulWidget {
  const new({
    required this.columns,
    required this.rows,
    this.onRowTap,
    this.sortColumn,
    this.sortAscending = true,
    this.onSort,
    super.key,
  });

  final List<DataColumnSpec> columns;
  final List<List<String>> rows;
  final ValueChanged<int>? onRowTap;
  final int? sortColumn;
  final bool sortAscending;
  final void Function(int column, bool ascending)? onSort;

  @override
  State<Prime29DataTable> createState() => _Prime29DataTableState();
}

class _Prime29DataTableState extends State<Prime29DataTable> {
  int? _hover;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    Widget cell(String text, DataColumnSpec col, TextStyle style) => Expanded(
      flex: col.flex,
      child: Text(
        text,
        textAlign: col.numeric ? TextAlign.right : TextAlign.left,
        overflow: TextOverflow.ellipsis,
        style: col.numeric
            ? style.copyWith(fontFeatures: context.text.price.fontFeatures)
            : style,
      ),
    );
    return Column(
      children: [
        Container(
          padding: EdgeInsets.symmetric(horizontal: s.s4, vertical: s.s3),
          decoration: BoxDecoration(
            color: c.surfaceSunken,
            border: Border(bottom: BorderSide(color: c.line)),
          ),
          child: Row(
            children: [
              for (var i = 0; i < widget.columns.length; i++)
                Expanded(
                  flex: widget.columns[i].flex,
                  child: InkWell(
                    onTap: widget.onSort == null
                        ? null
                        : () => widget.onSort!(
                            i,
                            !(widget.sortColumn == i) || !widget.sortAscending,
                          ),
                    child: Row(
                      mainAxisAlignment: widget.columns[i].numeric
                          ? MainAxisAlignment.end
                          : MainAxisAlignment.start,
                      children: [
                        Flexible(
                          child: Text(
                            widget.columns[i].label,
                            style: context.text.labelS.copyWith(
                              color: c.inkMuted,
                            ),
                          ),
                        ),
                        if (widget.sortColumn == i)
                          Icon(
                            widget.sortAscending
                                ? Prime29Icons.chevronDown
                                : Prime29Icons.chevronRight,
                            size: 14,
                            color: c.inkMuted,
                          ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            itemCount: widget.rows.length,
            itemBuilder: (context, r) => MouseRegion(
              onEnter: (_) => setState(() => _hover = r),
              onExit: (_) => setState(() => _hover = null),
              child: InkWell(
                onTap: widget.onRowTap == null
                    ? null
                    : () => widget.onRowTap!(r),
                child: Container(
                  constraints: BoxConstraints(minHeight: s.touchTarget),
                  padding: EdgeInsets.symmetric(
                    horizontal: s.s4,
                    vertical: s.s2,
                  ),
                  decoration: BoxDecoration(
                    color: _hover == r ? c.paper : c.surface,
                    border: Border(bottom: BorderSide(color: c.line)),
                  ),
                  child: Row(
                    children: [
                      for (var i = 0; i < widget.columns.length; i++)
                        cell(
                          i < widget.rows[r].length ? widget.rows[r][i] : '',
                          widget.columns[i],
                          context.text.bodyM,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A node in [MenuTree] (menu → category → item).
class MenuTreeNode {
  const new({
    required this.id,
    required this.label,
    this.children = const [],
    this.soldOut,
    this.subtitle,
  });

  final String id;
  final String label;
  final String? subtitle;
  final List<MenuTreeNode> children;

  /// Non-null for items: whether 86'd. Toggle shows inline.
  final bool? soldOut;
}

/// Menu tree with drag-to-reorder siblings and inline sold-out toggles.
class MenuTree extends StatelessWidget {
  const new({
    required this.nodes,
    required this.selectedId,
    required this.onSelect,
    required this.onReorder,
    this.onSoldOutChanged,
    this.readOnlyReorder = false,
    super.key,
  });

  final List<MenuTreeNode> nodes;
  final String? selectedId;
  final ValueChanged<String> onSelect;

  /// (parentId or null for roots, oldIndex, newIndex)
  final void Function(String? parentId, int oldIndex, int newIndex) onReorder;
  final void Function(String id, bool soldOut)? onSoldOutChanged;

  /// Toast-managed menus can't reorder upstream entities.
  final bool readOnlyReorder;

  @override
  Widget build(BuildContext context) => _level(context, null, nodes, 0);

  Widget _level(
    BuildContext context,
    String? parentId,
    List<MenuTreeNode> level,
    int depth,
  ) {
    return ReorderableListView(
      shrinkWrap: true,
      buildDefaultDragHandles: false,
      physics: depth == 0 ? null : const NeverScrollableScrollPhysics(),
      onReorderItem: (o, n) => onReorder(parentId, o, n),
      children: [
        for (var i = 0; i < level.length; i++)
          _node(context, level[i], i, depth, parentId),
      ],
    );
  }

  Widget _node(
    BuildContext context,
    MenuTreeNode node,
    int index,
    int depth,
    String? parentId,
  ) {
    final c = context.tokens;
    final s = context.space;
    final row = Material(
      color: node.id == selectedId ? c.tomatoTint : Colors.transparent,
      child: InkWell(
        onTap: () => onSelect(node.id),
        child: Padding(
          padding: EdgeInsets.only(left: s.s4 * depth + s.s2, right: s.s2),
          child: SizedBox(
            height: s.touchTarget + 4,
            child: Row(
              children: [
                if (!readOnlyReorder)
                  ReorderableDragStartListener(
                    index: index,
                    child: Semantics(
                      label: 'Reorder ${node.label}',
                      child: Padding(
                        padding: EdgeInsets.all(s.s2),
                        child: Icon(
                          Prime29Icons.dragHandle,
                          size: 18,
                          color: c.inkSubtle,
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        node.label,
                        overflow: TextOverflow.ellipsis,
                        style: depth == 0
                            ? context.text.titleS
                            : context.text.bodyM,
                      ),
                      if (node.subtitle != null)
                        Text(
                          node.subtitle!,
                          style: context.text.bodyS.copyWith(color: c.inkMuted),
                        ),
                    ],
                  ),
                ),
                if (node.soldOut != null && onSoldOutChanged != null)
                  Tooltip(
                    message: node.soldOut! ? 'Sold out' : 'Available',
                    child: Switch.adaptive(
                      value: !node.soldOut!,
                      onChanged: (v) => onSoldOutChanged!(node.id, !v),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    return Column(
      key: ValueKey('menu-node-${node.id}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        row,
        if (node.children.isNotEmpty)
          _level(context, node.id, node.children, depth + 1),
      ],
    );
  }
}

/// Image field with a 4:3 preview and pick/replace/remove actions. Picking
/// and cropping are done by the app (platform plugins) via [onPick].
class ImageCropField extends StatelessWidget {
  const new({
    required this.label,
    required this.onPick,
    this.imageUrl,
    this.onRemove,
    this.uploading = false,
    super.key,
  });

  final String label;
  final String? imageUrl;
  final VoidCallback onPick;
  final VoidCallback? onRemove;
  final bool uploading;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: context.text.titleS),
        SizedBox(height: s.s2),
        Stack(
          children: [
            FoodImage(url: imageUrl, fallbackLabel: '+', semanticLabel: label),
            if (uploading)
              Positioned.fill(
                child: ColoredBox(
                  color: c.scrim,
                  child: Center(
                    child: CircularProgressIndicator(color: c.onInk),
                  ),
                ),
              ),
          ],
        ),
        SizedBox(height: s.s2),
        Row(
          children: [
            Expanded(
              child: SecondaryButton(
                label: imageUrl == null ? 'Add photo' : 'Replace photo',
                icon: Prime29Icons.camera,
                onPressed: uploading ? null : onPick,
              ),
            ),
            if (imageUrl != null && onRemove != null) ...[
              SizedBox(width: s.s2),
              QuietButton(label: 'Remove', onPressed: onRemove, color: c.chili),
            ],
          ],
        ),
      ],
    );
  }
}

/// One opening range for a weekday (minutes since midnight, local time).
class HoursRange {
  const new({required this.opensMinutes, required this.closesMinutes});

  final int opensMinutes;
  final int closesMinutes;
}

/// Weekly hours editor: per day, multiple ranges, closed toggle.
class HoursEditor extends StatelessWidget {
  const new({
    required this.hours,
    required this.onChanged,
    required this.formatMinutes,
    super.key,
  });

  /// Index 0 = Monday … 6 = Sunday.
  final List<List<HoursRange>> hours;
  final ValueChanged<List<List<HoursRange>>> onChanged;

  /// e.g. 1110 → "6:30 PM".
  final String Function(int minutes) formatMinutes;

  static const weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  Future<int?> _pick(BuildContext context, int initial) async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial ~/ 60, minute: initial % 60),
    );
    return t == null ? null : t.hour * 60 + t.minute;
  }

  void _update(int day, List<HoursRange> ranges) {
    final next = [
      for (final d in hours) [...d],
    ];
    next[day] = ranges;
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return Column(
      children: [
        for (var d = 0; d < 7; d++)
          Padding(
            padding: EdgeInsets.symmetric(vertical: s.s2),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 120,
                  child: Padding(
                    padding: EdgeInsets.only(top: s.s3),
                    child: Text(weekdays[d], style: context.text.titleS),
                  ),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (hours[d].isEmpty)
                        Padding(
                          padding: EdgeInsets.only(top: s.s3),
                          child: Text(
                            'Closed',
                            style: context.text.bodyM.copyWith(
                              color: c.inkMuted,
                            ),
                          ),
                        ),
                      for (var r = 0; r < hours[d].length; r++)
                        Row(
                          children: [
                            TextButton(
                              onPressed: () async {
                                final m = await _pick(
                                  context,
                                  hours[d][r].opensMinutes,
                                );
                                if (m == null) return;
                                _update(d, [
                                  for (var i = 0; i < hours[d].length; i++)
                                    if (i == r)
                                      HoursRange(
                                        opensMinutes: m,
                                        closesMinutes:
                                            hours[d][r].closesMinutes,
                                      )
                                    else
                                      hours[d][i],
                                ]);
                              },
                              child: Text(
                                formatMinutes(hours[d][r].opensMinutes),
                              ),
                            ),
                            const Text('–'),
                            TextButton(
                              onPressed: () async {
                                final m = await _pick(
                                  context,
                                  hours[d][r].closesMinutes,
                                );
                                if (m == null) return;
                                _update(d, [
                                  for (var i = 0; i < hours[d].length; i++)
                                    if (i == r)
                                      HoursRange(
                                        opensMinutes: hours[d][r].opensMinutes,
                                        closesMinutes: m,
                                      )
                                    else
                                      hours[d][i],
                                ]);
                              },
                              child: Text(
                                formatMinutes(hours[d][r].closesMinutes),
                              ),
                            ),
                            IconButton(
                              tooltip: 'Remove hours',
                              icon: Icon(
                                Prime29Icons.close,
                                size: 18,
                                color: c.inkMuted,
                              ),
                              onPressed: () =>
                                  _update(d, [...hours[d]]..removeAt(r)),
                            ),
                          ],
                        ),
                      QuietButton(
                        label: hours[d].isEmpty
                            ? 'Add hours'
                            : 'Add another range',
                        onPressed: () => _update(d, [
                          ...hours[d],
                          const HoursRange(
                            opensMinutes: 11 * 60,
                            closesMinutes: 22 * 60,
                          ),
                        ]),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Delivery zone mode.
enum ZoneMode { radius, polygon }

/// Delivery zone editor chrome: mode switch, radius slider and fee fields.
/// The map itself is supplied by the app via [mapBuilder] (Google Maps lives
/// in the app, not the design system).
class ZoneMapEditor extends StatelessWidget {
  const new({
    required this.mode,
    required this.onModeChanged,
    required this.radiusMiles,
    required this.onRadiusChanged,
    required this.mapBuilder,
    this.footer,
    super.key,
  });

  final ZoneMode mode;
  final ValueChanged<ZoneMode> onModeChanged;
  final double radiusMiles;
  final ValueChanged<double> onRadiusChanged;
  final WidgetBuilder mapBuilder;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: s.s2,
          children: [
            ChoiceChip(
              label: const Text('Radius'),
              selected: mode == ZoneMode.radius,
              onSelected: (_) => onModeChanged(ZoneMode.radius),
            ),
            ChoiceChip(
              label: const Text('Draw area'),
              selected: mode == ZoneMode.polygon,
              onSelected: (_) => onModeChanged(ZoneMode.polygon),
            ),
          ],
        ),
        SizedBox(height: s.s3),
        ClipRRect(
          borderRadius: context.radius.rM,
          child: AspectRatio(aspectRatio: 4 / 3, child: mapBuilder(context)),
        ),
        if (mode == ZoneMode.radius) ...[
          SizedBox(height: s.s3),
          Text(
            'Radius: ${radiusMiles.toStringAsFixed(1)} mi',
            style: context.text.titleS,
          ),
          Slider.adaptive(
            value: radiusMiles.clamp(0.5, 15),
            min: 0.5,
            max: 15,
            divisions: 29,
            label: '${radiusMiles.toStringAsFixed(1)} mi',
            onChanged: onRadiusChanged,
          ),
        ] else
          Padding(
            padding: EdgeInsets.only(top: s.s2),
            child: Text(
              'Tap the map to add points. '
              'Tap the first point to close the area.',
              style: context.text.bodyS.copyWith(
                color: context.tokens.inkMuted,
              ),
            ),
          ),
        if (footer != null) ...[SizedBox(height: s.s4), footer!],
      ],
    );
  }
}

/// "Toast ✓ / Toast ⚠" POS sync badge for order tickets.
class PosSyncBadge extends StatelessWidget {
  const new({required this.ok, this.label = 'Toast', super.key});

  final bool ok;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return StatusPill(
      label: label,
      icon: ok ? Prime29Icons.checkCircle : Prime29Icons.warning,
      color: ok ? c.basil : c.chili,
      tint: ok ? c.basilTint : c.chiliTint,
    );
  }
}
