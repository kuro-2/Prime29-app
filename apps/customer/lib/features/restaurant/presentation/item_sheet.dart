import 'dart:async';

import 'package:customer/app/providers.dart';
import 'package:customer/features/cart/application/cart_controller.dart';
import 'package:customer/features/restaurant/application/item_sheet_controller.dart';
import 'package:customer/features/restaurant/application/restaurant_providers.dart';
import 'package:customer/features/restaurant/presentation/add_to_cart.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_core/prime29_core.dart';
import 'package:prime29_data/prime29_data.dart';
import 'package:prime29_ui/prime29_ui.dart' hide Placement;
import 'package:prime29_ui/prime29_ui.dart' as ui show Placement;

/// DESIGN.md §8.4 / PRD §4.4: photo, modifier groups with min/max and pizza
/// placement, note, quantity, "Add to cart · $18.49". Missing required
/// groups: scroll to the first, shake it, warning haptic.
Future<void> showItemSheet(
  BuildContext context, {
  required RestaurantPageData data,
  required MenuItem item,
  CartLine? editing,
  String? heroTag,
}) => showPrime29Sheet<void>(
  context,
  expand: true,
  builder: (_) =>
      _ItemSheet(data: data, item: item, editing: editing, heroTag: heroTag),
);

class _ItemSheet extends ConsumerStatefulWidget {
  const new({
    required this.data,
    required this.item,
    this.editing,
    this.heroTag,
  });

  final String? heroTag;

  final RestaurantPageData data;
  final MenuItem item;
  final CartLine? editing;

  @override
  ConsumerState<_ItemSheet> createState() => _ItemSheetState();
}

class _ItemSheetState extends ConsumerState<_ItemSheet> {
  final _groupKeys = <String, GlobalKey>{};
  final _shakers = <String, ShakeController>{};
  final GlobalKey<State<StatefulWidget>> _addKey = GlobalKey();
  late final _notes = TextEditingController(text: widget.editing?.notes);

  ItemSheetControllerProvider get _provider =>
      itemSheetControllerProvider(widget.item, editing: widget.editing);

  @override
  void initState() {
    super.initState();
    if (widget.editing == null) {
      ref.read(analyticsProvider).track(AnalyticsEvent.viewItem, {
        'item_id': widget.item.id,
        'restaurant_id': widget.data.restaurant.id,
      });
    }
  }

  @override
  void dispose() {
    for (final s in _shakers.values) {
      s.dispose();
    }
    _notes.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final controller = ref.read(_provider.notifier);
    final missing = controller.validate();
    if (missing != null) {
      final ctx = _groupKeys[missing]?.currentContext;
      if (ctx != null) {
        await Scrollable.ensureVisible(
          ctx,
          alignment: 0.1,
          duration: context.reduceMotion
              ? Duration.zero
              : context.motion.base.duration,
        );
      }
      _shakers[missing]?.shake();
      return;
    }
    final cart = ref.read(cartControllerProvider.notifier);
    final editing = widget.editing;
    if (editing != null) {
      cart.replaceLine(editing.lineId, controller.toLine(editing.lineId));
      Prime29Haptics.success();
      if (mounted) Navigator.of(context).pop();
      return;
    }
    final from = _addKey.currentContext == null
        ? null
        : centerOf(_addKey.currentContext!);
    final navigator = Navigator.of(context);
    final added = await addLineToCart(
      context,
      ref,
      widget.data,
      controller.toLine(cart.newLineId()),
      from: from,
      thumbnail: FoodImage(
        url: mediaUrl(widget.item.imagePath, width: 160),
        fallbackLabel: widget.item.name,
        aspectRatio: 1,
      ),
    );
    if (added && mounted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(_provider);
    final controller = ref.read(_provider.notifier);
    final item = widget.item;
    final s = context.space;
    final c = context.tokens;
    final now = ref.watch(clockProvider)();
    final unavailable = widget.data.unavailableFor(item.id);
    final soldOut = item.isSoldOut(now);
    final issues = {for (final i in state.config.issues) i.groupId: i.message};

    for (final g in item.modifierGroups) {
      _groupKeys.putIfAbsent(g.id, GlobalKey.new);
      _shakers.putIfAbsent(g.id, ShakeController.new);
    }

    final total = Money(state.totalEstimateCents).format();
    final blockedLabel = soldOut ? 'Sold out today' : unavailable;

    return Column(
      children: [
        Expanded(
          child: ListView(
            children: [
              Stack(
                children: [
                  FoodImage(
                    url: mediaUrl(item.imagePath, width: 900),
                    fallbackLabel: item.name,
                    borderRadius: context.radius.sheetTop,
                    heroTag: widget.heroTag,
                    semanticLabel: item.name,
                  ),
                  Positioned(
                    top: s.s3,
                    right: s.s3,
                    child: Prime29IconButton(
                      icon: Prime29Icons.close,
                      semanticLabel: 'Close',
                      background: c.surface,
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(s.s5, s.s5, s.s5, s.s2),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(item.name, style: context.text.titleL),
                    SizedBox(height: s.s1),
                    Text(
                      [
                        Money(item.priceCents).format(),
                        ?UsFormat.calories(item.calories, item.caloriesMax),
                      ].join(' · '),
                      style: context.text.bodyM.copyWith(color: c.inkMuted),
                    ),
                    if (item.description != null) ...[
                      SizedBox(height: s.s3),
                      Text(item.description!, style: context.text.bodyM),
                    ],
                    if (item.allergens.isNotEmpty) ...[
                      SizedBox(height: s.s3),
                      Row(
                        children: [
                          Icon(
                            Prime29Icons.allergen,
                            size: s.s4,
                            color: c.inkMuted,
                          ),
                          SizedBox(width: s.s1),
                          Expanded(
                            child: Text(
                              'Contains '
                              '${item.allergens.map(_allergen).join(', ')}',
                              style: context.text.bodyS.copyWith(
                                color: c.inkMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (blockedLabel != null) ...[
                      SizedBox(height: s.s3),
                      InfoBanner(tone: Tone.warning, message: blockedLabel),
                    ],
                  ],
                ),
              ),
              for (final g in item.modifierGroups)
                ShakeOnError(
                  controller: _shakers[g.id]!,
                  child: _GroupSection(
                    key: _groupKeys[g.id],
                    group: g,
                    config: state.config,
                    issue: state.attempted ? issues[g.id] : null,
                    now: now,
                    onToggle: (m) => controller.toggle(g, m),
                    onPlace: (m, p) => controller.place(g.id, m, p),
                  ),
                ),
              if (item.allowNotes)
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: s.s5),
                  child: ExpansionTile(
                    tilePadding: EdgeInsets.zero,
                    leading: const Icon(Prime29Icons.note),
                    title: const Text('Add a note'),
                    initiallyExpanded: state.notes.isNotEmpty,
                    children: [
                      Prime29TextField(
                        label: 'Special instructions',
                        hint: 'e.g. extra crispy, sauce on the side',
                        controller: _notes,
                        maxLines: 3,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: controller.setNotes,
                      ),
                      SizedBox(height: s.s3),
                    ],
                  ),
                ),
              SizedBox(height: s.s6),
            ],
          ),
        ),
        StickyBottomBar(
          leading: QuantityStepper(
            value: state.quantity,
            itemName: item.name,
            onChanged: controller.setQuantity,
          ),
          child: PrimaryButton(
            key: _addKey,
            label:
                blockedLabel ??
                (widget.editing == null ? 'Add to cart' : 'Update cart'),
            trailing: blockedLabel == null ? total : null,
            semanticLabel:
                blockedLabel ??
                '${widget.editing == null ? 'Add to cart' : 'Update cart'}, '
                    '${Money(state.totalEstimateCents).semanticLabel}',
            onPressed: blockedLabel == null ? () => unawaited(_submit()) : null,
          ),
        ),
      ],
    );
  }

  static String _allergen(String a) => switch (a) {
    'tree_nuts' => 'tree nuts',
    _ => a.replaceAll('_', ' '),
  };
}

class _GroupSection extends StatelessWidget {
  const new({
    required this.group,
    required this.config,
    required this.now,
    required this.onToggle,
    required this.onPlace,
    this.issue,
    super.key,
  });

  final ModifierGroup group;
  final ItemConfig config;
  final DateTime now;
  final String? issue;
  final ValueChanged<String> onToggle;
  final void Function(String modifierId, ToppingPlacement placement) onPlace;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final c = context.tokens;
    final single = group.selection == ModifierSelection.single;
    final count = config.selectedIn(group.id).length;
    final atMax =
        !single && group.maxSelect != null && count >= group.maxSelect!;
    final charged = config.chargedPrices();
    return Padding(
      padding: EdgeInsets.fromLTRB(s.s5, s.s4, s.s5, s.s2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(group.name, style: context.text.titleS),
          ),
          SizedBox(height: s.s1),
          Text(
            issue == null
                ? ItemConfig.helperFor(group)
                : '${ItemConfig.helperFor(group)} · $issue',
            style: context.text.bodyS.copyWith(
              color: issue == null ? c.inkMuted : c.chili,
            ),
          ),
          SizedBox(height: s.s2),
          for (final m in group.modifiers)
            if (m.active) ...[
              _option(context, m, single, atMax, charged),
              if (group.allowPlacement && config.isSelected(group.id, m.id))
                Padding(
                  padding: EdgeInsets.only(left: s.s10, bottom: s.s2),
                  child: PlacementPicker(
                    value: ui.Placement.values.byName(
                      (config.placementOf(group.id, m.id) ??
                              ToppingPlacement.whole)
                          .name,
                    ),
                    onChanged: (p) =>
                        onPlace(m.id, ToppingPlacement.values.byName(p.name)),
                  ),
                ),
            ],
        ],
      ),
    );
  }

  Widget _option(
    BuildContext context,
    Modifier m,
    bool single,
    bool atMax,
    Map<String, int> charged,
  ) {
    final selected = config.isSelected(group.id, m.id);
    final soldOut = m.soldOutUntil != null && m.soldOutUntil!.isAfter(now);
    final price = selected ? (charged[m.id] ?? m.priceCents) : m.priceCents;
    final trailing = soldOut
        ? 'Sold out'
        : price > 0
        ? '+${Money(price).format()}'
        : (selected && m.priceCents > 0 ? 'Free' : null);
    final subtitle = m.calories == null ? null : '${m.calories} cal';
    final enabled = !soldOut && (single || selected || !atMax);
    final label = m.name;
    return single
        ? RadioRow(
            label: label,
            selected: selected,
            subtitle: subtitle,
            trailing: trailing,
            enabled: enabled,
            onTap: () => onToggle(m.id),
          )
        : CheckRow(
            label: label,
            selected: selected,
            subtitle: subtitle,
            trailing: trailing,
            enabled: enabled,
            onTap: () => onToggle(m.id),
          );
  }
}
