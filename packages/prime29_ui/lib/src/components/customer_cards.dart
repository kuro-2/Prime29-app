import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/components/feedback.dart';
import 'package:prime29_ui/src/components/food_image.dart';
import 'package:prime29_ui/src/components/qsr.dart';
import 'package:prime29_ui/src/icons/prime29_icons.dart';
import 'package:prime29_ui/src/motion/celebration.dart';
import 'package:prime29_ui/src/motion/press_scale.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';

/// Restaurant card: 16:9 cover, overlapping logo, name, meta row, offer tag
/// and a closed overlay ("Opens 11:00 AM") (DESIGN.md §7).
class RestaurantCard extends StatelessWidget {
  const new({
    required this.name,
    required this.meta,
    required this.onTap,
    this.coverUrl,
    this.logoUrl,
    this.offer,
    this.closedLabel,
    this.rating,
    super.key,
  });

  final String name;

  /// "Pizza · 25–35 min · $1.99 delivery · 1.2 mi"
  final String meta;
  final VoidCallback onTap;
  final String? coverUrl;
  final String? logoUrl;
  final String? offer;

  /// Non-null when closed, e.g. "Opens 11:00 AM".
  final String? closedLabel;

  /// e.g. "4.7"
  final String? rating;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return Semantics(
      button: true,
      label: [
        name,
        meta,
        if (rating != null) 'rated $rating',
        ?offer,
        if (closedLabel != null) 'Closed, $closedLabel',
      ].join(', '),
      excludeSemantics: true,
      child: PressScale(
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Container(
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: context.radius.rM,
              border: Border.all(color: c.line),
              boxShadow: context.elevation.e1,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    FoodImage(
                      url: coverUrl,
                      fallbackLabel: name,
                      aspectRatio: 2.2,
                      borderRadius: BorderRadius.zero,
                    ),
                    if (closedLabel != null)
                      Positioned.fill(
                        child: ColoredBox(
                          color: c.scrim,
                          child: Center(
                            child: Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: s.s3,
                                vertical: s.s1,
                              ),
                              decoration: ShapeDecoration(
                                color: c.surface,
                                shape: const StadiumBorder(),
                              ),
                              child: Text(
                                closedLabel!,
                                style: context.text.labelS,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (offer != null)
                      Positioned(
                        left: s.s3,
                        top: s.s3,
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: s.s2,
                            vertical: 2,
                          ),
                          decoration: ShapeDecoration(
                            color: c.plum,
                            shape: const StadiumBorder(),
                          ),
                          child: Text(
                            offer!,
                            style: context.text.labelS.copyWith(
                              color: c.onPlum,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Padding(
                  padding: EdgeInsets.all(s.s3),
                  child: Row(
                    children: [
                      LogoAvatar(url: logoUrl, name: name, size: 40),
                      SizedBox(width: s.s3),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(name, style: context.text.titleM),
                            Text(
                              meta,
                              style: context.text.bodyS.copyWith(
                                color: c.inkMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (rating != null) ...[
                        SizedBox(width: s.s2),
                        Icon(Prime29Icons.starFill, size: 14, color: c.accent),
                        SizedBox(width: s.s1),
                        Text(rating!, style: context.text.labelS),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Menu item: text left, 96×96 photo right with an overlapping "+" quick-add
/// button, badges and "from $" price. Sold-out items are greyed.
class MenuItemTile extends StatelessWidget {
  const new({
    required this.name,
    required this.price,
    required this.onTap,
    this.description,
    this.imageUrl,
    this.calories,
    this.badges = const [],
    this.onQuickAdd,
    this.soldOut = false,
    this.unavailableLabel,
    this.heroTag,
    this.semanticPrice,
    super.key,
  });

  final String name;

  /// "$14.99" or "from $12.99".
  final String price;
  final String? semanticPrice;
  final VoidCallback onTap;
  final String? description;
  final String? imageUrl;

  /// "880 cal" or "720–1,050 cal".
  final String? calories;
  final List<String> badges;
  final VoidCallback? onQuickAdd;
  final bool soldOut;

  /// e.g. "Available from 11:00 AM" for time-based menus.
  final String? unavailableLabel;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    final muted = soldOut || unavailableLabel != null;
    final status = soldOut ? 'Sold out today' : unavailableLabel;
    return Semantics(
      button: true,
      label: [
        name,
        semanticPrice ?? price,
        ?calories,
        ...badges,
        ?status,
      ].join(', '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        child: Opacity(
          opacity: muted ? 0.55 : 1,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: s.s4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (badges.isNotEmpty) ...[
                        Wrap(
                          spacing: s.s1,
                          runSpacing: s.s1,
                          children: [
                            for (final b in badges)
                              Prime29Tag(
                                label: b,
                                tone: b == 'Popular'
                                    ? Tone.accent
                                    : Tone.neutral,
                              ),
                          ],
                        ),
                        SizedBox(height: s.s2),
                      ],
                      Text(name, style: context.text.titleM),
                      if (description != null && description!.isNotEmpty) ...[
                        SizedBox(height: s.s1),
                        Text(
                          description!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.bodyM.copyWith(color: c.inkMuted),
                        ),
                      ],
                      SizedBox(height: s.s2),
                      Wrap(
                        spacing: s.s2,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(price, style: context.text.price),
                          if (calories != null)
                            Text(
                              calories!,
                              style: context.text.bodyS.copyWith(
                                color: c.inkMuted,
                              ),
                            ),
                        ],
                      ),
                      if (status != null) ...[
                        SizedBox(height: s.s1),
                        Text(
                          status,
                          style: context.text.labelS.copyWith(color: c.chili),
                        ),
                      ],
                    ],
                  ),
                ),
                if (imageUrl != null || onQuickAdd != null) ...[
                  SizedBox(width: s.s4),
                  SizedBox(
                    width: 104,
                    height: 104,
                    child: Stack(
                      children: [
                        SizedBox.square(
                          dimension: 96,
                          child: FoodImage(
                            url: imageUrl,
                            fallbackLabel: name,
                            aspectRatio: 1,
                            heroTag: heroTag,
                          ),
                        ),
                        if (onQuickAdd != null && !muted)
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Semantics(
                              button: true,
                              label: 'Add $name',
                              child: Material(
                                color: c.surface,
                                shape: CircleBorder(
                                  side: BorderSide(color: c.line),
                                ),
                                elevation: 0,
                                child: InkWell(
                                  customBorder: const CircleBorder(),
                                  onTap: onQuickAdd,
                                  child: SizedBox.square(
                                    dimension: 40,
                                    child: Icon(
                                      Prime29Icons.plus,
                                      size: 20,
                                      color: c.ink,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Cart line with modifiers summary, quantity and price; swipe to remove.
class CartLineTile extends StatelessWidget {
  const new({
    required this.id,
    required this.name,
    required this.quantity,
    required this.price,
    required this.onTap,
    required this.onRemove,
    this.modifiers,
    this.notes,
    this.unavailable = false,
    this.imageUrl,
    this.onQuantityChanged,
    super.key,
  });

  final String id;
  final String name;
  final int quantity;
  final String? imageUrl;

  /// Shows a − n + stepper; 0 removes the line.
  final ValueChanged<int>? onQuantityChanged;
  final String price;
  final String? modifiers;
  final String? notes;
  final bool unavailable;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return Dismissible(
      key: ValueKey('cart-line-$id'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: EdgeInsets.only(right: s.s5),
        color: c.chiliTint,
        child: Icon(Prime29Icons.delete, color: c.chili),
      ),
      child: Semantics(
        button: true,
        label: ['$quantity × $name', price, ?modifiers].join(', '),
        hint: 'Double tap to edit. Swipe left to remove.',
        customSemanticsActions: {
          const CustomSemanticsAction(label: 'Remove'): onRemove,
        },
        excludeSemantics: true,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: s.screenPhone,
            vertical: s.s1 + 2,
          ),
          child: Material(
            color: c.surface,
            shape: RoundedRectangleBorder(
              borderRadius: context.radius.rM,
              side: BorderSide(color: c.line),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: EdgeInsets.all(s.s3),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox.square(
                      dimension: 56,
                      child: FoodImage(
                        url: imageUrl,
                        fallbackLabel: name,
                        aspectRatio: 1,
                        borderRadius: context.radius.rS,
                      ),
                    ),
                    SizedBox(width: s.s3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            spacing: s.s2,
                            children: [
                              Text(
                                onQuantityChanged == null
                                    ? '$quantity× $name'
                                    : name,
                                style: context.text.titleS,
                              ),
                              Text(price, style: context.text.price),
                            ],
                          ),
                          if (modifiers != null)
                            Text(
                              modifiers!,
                              style: context.text.bodyS.copyWith(
                                color: c.inkMuted,
                              ),
                            ),
                          if (notes != null)
                            Text(
                              '“$notes”',
                              style: context.text.bodyS.copyWith(
                                color: c.inkMuted,
                              ),
                            ),
                          if (unavailable)
                            Text(
                              'No longer available',
                              style: context.text.labelS.copyWith(
                                color: c.chili,
                              ),
                            ),
                          if (onQuantityChanged != null && !unavailable) ...[
                            SizedBox(height: s.s2),
                            Align(
                              alignment: Alignment.centerLeft,
                              child: SizedBox(
                                width: 132,
                                child: BagStepper(
                                  quantity: quantity,
                                  suffix: '',
                                  height: 36,
                                  onIncrement: () =>
                                      onQuantityChanged!(quantity + 1),
                                  onDecrement: () =>
                                      onQuantityChanged!(quantity - 1),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One row of a [PriceBreakdown].
class PriceLine {
  const new({
    required this.label,
    required this.amount,
    this.semanticAmount,
    this.info,
    this.emphasis = false,
    this.tone,
  });

  final String label;
  final String amount;
  final String? semanticAmount;

  /// Explanation shown in a sheet when the "i" is tapped.
  final String? info;
  final bool emphasis;

  /// e.g. success tone for discounts.
  final Tone? tone;
}

/// Label left, tabular amount right; fees get an "i" that explains them.
class PriceBreakdown extends StatelessWidget {
  const new({required this.lines, this.onInfo, super.key});

  final List<PriceLine> lines;
  final void Function(PriceLine line)? onInfo;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return Column(
      children: [
        for (final l in lines) ...[
          if (l.emphasis) Divider(height: s.s5),
          Semantics(
            label: '${l.label}, ${l.semanticAmount ?? l.amount}',
            excludeSemantics: true,
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: s.s1),
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      l.label,
                      style: l.emphasis
                          ? context.text.titleM
                          : context.text.bodyM.copyWith(color: c.inkMuted),
                    ),
                  ),
                  if (l.info != null)
                    InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onInfo == null ? null : () => onInfo!(l),
                      child: Padding(
                        padding: EdgeInsets.all(s.s1),
                        child: Icon(
                          Prime29Icons.info,
                          size: 16,
                          color: c.inkSubtle,
                        ),
                      ),
                    ),
                  const Spacer(),
                  Text(
                    l.amount,
                    style:
                        (l.emphasis ? context.text.titleM : context.text.price)
                            .copyWith(
                              fontFeatures: context.text.price.fontFeatures,
                              color: l.tone == Tone.success ? c.basil : null,
                              fontWeight: l.emphasis ? null : FontWeight.w400,
                            ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// One step of the order tracker.
class TrackerStep {
  const new({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

/// Horizontal 5-step tracker: progress line fills between steps (`gentle`),
/// the current step breathes (only idle animation; off under reduce-motion).
/// Status is icon + label, never colour alone.
class OrderStatusTracker extends StatelessWidget {
  const new({
    required this.steps,
    required this.currentIndex,
    this.failed = false,
    super.key,
  });

  final List<TrackerStep> steps;
  final int currentIndex;

  /// Cancelled / rejected: shown in chili.
  final bool failed;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    final active = failed ? c.chili : c.tomato;
    final progress = steps.length <= 1
        ? 1.0
        : (currentIndex / (steps.length - 1)).clamp(0.0, 1.0);
    return Semantics(
      label:
          'Order status: '
          '${steps[currentIndex.clamp(0, steps.length - 1)].label}, '
          'step ${currentIndex + 1} of ${steps.length}',
      liveRegion: true,
      excludeSemantics: true,
      child: Column(
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final inset = constraints.maxWidth / steps.length / 2;
              return SizedBox(
                height: 44,
                child: Stack(
                  alignment: Alignment.centerLeft,
                  children: [
                    Positioned(
                      left: inset,
                      right: inset,
                      child: Container(height: 3, color: c.line),
                    ),
                    Positioned(
                      left: inset,
                      right: inset,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(end: progress),
                          duration: context.reduceMotion
                              ? Duration.zero
                              : context.motion.gentle.duration,
                          curve: context.motion.gentle.curve,
                          builder: (context, v, _) => FractionallySizedBox(
                            widthFactor: v,
                            child: Container(height: 3, color: active),
                          ),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        for (var i = 0; i < steps.length; i++)
                          Expanded(
                            child: Center(
                              child: _StepDot(
                                icon: steps[i].icon,
                                done: i < currentIndex,
                                current: i == currentIndex,
                                color: active,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
          SizedBox(height: s.s2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var i = 0; i < steps.length; i++)
                Expanded(
                  child: Text(
                    steps[i].label,
                    textAlign: TextAlign.center,
                    style:
                        (i == currentIndex
                                ? context.text.labelS
                                : context.text.bodyS)
                            .copyWith(
                              color: i <= currentIndex ? c.ink : c.inkSubtle,
                            ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepDot extends StatelessWidget {
  const new({
    required this.icon,
    required this.done,
    required this.current,
    required this.color,
  });

  final IconData icon;
  final bool done;
  final bool current;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final dot = AnimatedContainer(
      duration: context.motion.base.duration,
      width: current ? 44 : 32,
      height: current ? 44 : 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: done || current ? color : c.surface,
        border: Border.all(color: done || current ? color : c.line, width: 2),
      ),
      child: Icon(
        done ? Prime29Icons.check : icon,
        size: current ? 22 : 16,
        color: done || current ? c.onTomato : c.inkSubtle,
      ),
    );
    return current ? Breathing(child: dot) : dot;
  }
}

/// Compact order card for Orders history / "Order again".
class OrderCard extends StatelessWidget {
  const new({
    required this.restaurantName,
    required this.summary,
    required this.status,
    required this.total,
    required this.onTap,
    this.statusTone = Tone.neutral,
    this.logoUrl,
    this.onReorder,
    this.trailing,
    super.key,
  });

  final String restaurantName;

  /// "2 items · Fri, Dec 12"
  final String summary;
  final String status;
  final Tone statusTone;
  final String total;
  final String? logoUrl;
  final VoidCallback onTap;
  final VoidCallback? onReorder;

  /// e.g. a mini tracker for active orders.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return Card(
      child: InkWell(
        borderRadius: context.radius.rM,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(s.cardInset),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  LogoAvatar(url: logoUrl, name: restaurantName, size: 40),
                  SizedBox(width: s.s3),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(restaurantName, style: context.text.titleS),
                        Text(
                          summary,
                          style: context.text.bodyS.copyWith(color: c.inkMuted),
                        ),
                      ],
                    ),
                  ),
                  Text(total, style: context.text.price),
                ],
              ),
              SizedBox(height: s.s3),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: s.s2,
                children: [
                  Prime29Tag(label: status, tone: statusTone),
                  if (onReorder != null)
                    TextButton.icon(
                      onPressed: onReorder,
                      icon: const Icon(Prime29Icons.bag, size: 18),
                      label: const Text('Reorder'),
                    ),
                ],
              ),
              if (trailing != null) ...[SizedBox(height: s.s3), trailing!],
            ],
          ),
        ),
      ),
    );
  }
}
