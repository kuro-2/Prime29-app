import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/components/containers.dart';
import 'package:prime29_ui/src/components/food_art.dart';
import 'package:prime29_ui/src/components/food_image.dart';
import 'package:prime29_ui/src/icons/prime29_icons.dart';
import 'package:prime29_ui/src/motion/press_scale.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';

/// Pickup location row: pin, bold "Pickup · Main St", muted ready time.
class LocationRow extends StatelessWidget {
  const new({required this.title, this.trailing, this.onTap, super.key});

  final String title;
  final String? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return Semantics(
      button: onTap != null,
      label: [title, ?trailing].join(', '),
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: context.radius.rS,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: s.touchTarget - 8),
          child: Row(
            children: [
              Icon(Prime29Icons.location, size: 20, color: c.accent),
              SizedBox(width: s.s2),
              Flexible(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: context.text.bodyM.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (onTap != null)
                Icon(Prime29Icons.chevronDown, size: 16, color: c.inkMuted),
              const Spacer(),
              if (trailing != null)
                Text(
                  trailing!,
                  style: context.text.bodyS.copyWith(color: c.inkMuted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Search field shaped as a pill (tappable; opens the search screen).
class SearchPill extends StatelessWidget {
  const new({required this.hint, required this.onTap, super.key});

  final String hint;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return Semantics(
      button: true,
      label: hint,
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        shape: StadiumBorder(side: BorderSide(color: c.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: SizedBox(
            height: s.touchTarget,
            child: Row(
              children: [
                SizedBox(width: s.s4),
                Icon(Prime29Icons.search, size: 20, color: c.inkMuted),
                SizedBox(width: s.s2),
                Expanded(
                  child: Text(
                    hint,
                    style: context.text.bodyM.copyWith(color: c.inkMuted),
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

/// Offer hero tone: plum (default), magenta (alt), blush (soft).
enum OfferTone { plum, magenta, blush }

/// Swipeable deal card: 306×168, name + price, the real saving, "Add deal".
class OfferHeroCard extends StatelessWidget {
  const new({
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.actionLabel = 'Add deal',
    this.tone = OfferTone.plum,
    this.art = FoodKind.burger,
    this.imageUrl,
    super.key,
  });

  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onTap;
  final OfferTone tone;
  final FoodKind art;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    final (bg, fg, btnBg, btnFg) = switch (tone) {
      OfferTone.plum => (c.plum, c.onPlum, c.magenta, c.onMagenta),
      OfferTone.magenta => (c.magenta, c.onMagenta, c.surface, c.accent),
      OfferTone.blush => (c.blush, c.ink, c.magenta, c.onMagenta),
    };
    return Semantics(
      button: true,
      label: '$title. $subtitle. $actionLabel',
      excludeSemantics: true,
      child: PressScale(
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 306,
            height: 168,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: context.radius.rM,
            ),
            child: Stack(
              children: [
                Positioned(
                  right: -14,
                  bottom: -10,
                  child: imageUrl == null
                      ? FoodArt(art, size: 150)
                      : ClipOval(
                          child: SizedBox.square(
                            dimension: 140,
                            child: FoodImage(
                              url: imageUrl,
                              fallbackLabel: title,
                              aspectRatio: 1,
                            ),
                          ),
                        ),
                ),
                Padding(
                  padding: EdgeInsets.all(s.s4),
                  child: SizedBox(
                    width: 170,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Flexible(
                                child: Text(
                                  title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.titleL.copyWith(
                                    color: fg,
                                    fontWeight: FontWeight.w800,
                                    height: 24 / 21,
                                  ),
                                ),
                              ),
                              SizedBox(height: s.s1),
                              Flexible(
                                child: Text(
                                  subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: context.text.bodyS.copyWith(
                                    color: fg.withValues(alpha: 0.85),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: s.s2),
                        Container(
                          height: 36,
                          padding: EdgeInsets.symmetric(horizontal: s.s4),
                          alignment: Alignment.center,
                          constraints: const BoxConstraints(maxWidth: 140),
                          decoration: ShapeDecoration(
                            color: btnBg,
                            shape: const StadiumBorder(),
                          ),
                          child: Text(
                            actionLabel,
                            style: context.text.label.copyWith(
                              color: btnFg,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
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

/// Carousel dots: 7 px circles; the active one is an 18 px accent pill.
class PageDots extends StatelessWidget {
  const new({required this.count, required this.index, super.key});

  final int count;
  final int index;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < count; i++)
            AnimatedContainer(
              duration: context.reduceMotion
                  ? Duration.zero
                  : context.motion.quick.duration,
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: i == index ? 18 : 7,
              height: 7,
              decoration: ShapeDecoration(
                color: i == index ? c.accent : c.line,
                shape: const StadiumBorder(),
              ),
            ),
        ],
      ),
    );
  }
}

/// Category circle: blush disc with art, accent ring when selected.
class CategoryCircle extends StatelessWidget {
  const new({
    required this.label,
    required this.selected,
    required this.onTap,
    this.art,
    this.icon,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final FoodKind? art;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          width: 64,
          child: Column(
            children: [
              AnimatedContainer(
                duration: context.reduceMotion
                    ? Duration.zero
                    : context.motion.quick.duration,
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: c.blush,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: selected ? c.accent : c.blush,
                    width: 2,
                  ),
                ),
                alignment: Alignment.center,
                child: art != null
                    ? FoodArt(art!, size: 36)
                    : Icon(
                        icon ?? Prime29Icons.star,
                        size: 22,
                        color: c.accent,
                      ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.labelS.copyWith(
                  color: selected ? c.accent : c.ink,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Small ghost pill used for "Sort" and similar header actions.
class PillButton extends StatelessWidget {
  const new({
    required this.label,
    required this.onPressed,
    this.icon,
    super.key,
  });

  final String label;
  final VoidCallback onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: c.surface,
        shape: StadiumBorder(side: BorderSide(color: c.line)),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onPressed,
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: s.s3, vertical: s.s2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16, color: c.ink),
                  SizedBox(width: s.s1),
                ],
                Text(label, style: context.text.labelS),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Magenta pill stepper: "− 2 in bag +".
class BagStepper extends StatelessWidget {
  const new({
    required this.quantity,
    required this.onIncrement,
    required this.onDecrement,
    this.height = 44,
    this.suffix = 'in bag',
    super.key,
  });

  final int quantity;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final double height;
  final String suffix;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    Widget btn(IconData icon, String label, VoidCallback onTap) => Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: height * 0.82,
          height: height,
          child: Icon(icon, size: 16, color: c.onMagenta),
        ),
      ),
    );
    return Material(
      color: c.magenta,
      shape: const StadiumBorder(),
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            btn(Prime29Icons.minus, 'Remove one', onDecrement),
            Expanded(
              child: Text(
                '$quantity $suffix',
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: context.text.label.copyWith(
                  color: c.onMagenta,
                  fontSize: 13,
                ),
              ),
            ),
            btn(Prime29Icons.plus, 'Add one', onIncrement),
          ],
        ),
      ),
    );
  }
}

/// Grid food card: blush image well with tag + favourite, name, calories,
/// price and a full-width "Add +" that becomes a [BagStepper]. Give it a
/// bounded height (grid cells); the name shrinks to fit at large text.
class FoodCard extends StatelessWidget {
  const new({
    required this.name,
    required this.price,
    required this.onTap,
    required this.onAdd,
    this.calories,
    this.imageUrl,
    this.tag,
    this.quantity = 0,
    this.onRemove,
    this.favorite,
    this.onFavorite,
    this.soldOut = false,
    this.heroTag,
    super.key,
  });

  final String name;
  final String price;
  final VoidCallback onTap;
  final VoidCallback onAdd;
  final VoidCallback? onRemove;
  final String? calories;
  final String? imageUrl;
  final String? tag;
  final int quantity;
  final bool? favorite;
  final VoidCallback? onFavorite;
  final bool soldOut;
  final Object? heroTag;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return Semantics(
      container: true,
      child: Container(
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: context.radius.rM,
          border: Border.all(color: c.line),
          boxShadow: context.elevation.e1,
        ),
        clipBehavior: Clip.antiAlias,
        child: Opacity(
          opacity: soldOut ? 0.55 : 1,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                button: true,
                label: [
                  name,
                  price,
                  ?calories,
                  if (soldOut) 'Sold out',
                ].join(', '),
                excludeSemantics: true,
                child: GestureDetector(
                  onTap: onTap,
                  child: SizedBox(
                    height: 116,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: ColoredBox(
                            color: c.blush,
                            child: imageUrl == null
                                ? Center(
                                    child: Hero(
                                      tag: heroTag ?? Object(),
                                      child: FoodArt(
                                        foodKindFor(name),
                                        size: 92,
                                      ),
                                    ),
                                  )
                                : FoodImage(
                                    url: imageUrl,
                                    fallbackLabel: name,
                                    aspectRatio: 0,
                                    heroTag: heroTag,
                                  ),
                          ),
                        ),
                        if (tag != null || soldOut)
                          Positioned(
                            left: s.s2,
                            top: s.s2,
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
                                soldOut ? 'Sold out' : tag!,
                                style: context.text.labelS.copyWith(
                                  color: c.onPlum,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ),
                        if (onFavorite != null)
                          Positioned(
                            right: s.s1,
                            top: s.s1,
                            child: Semantics(
                              button: true,
                              toggled: favorite ?? false,
                              label: 'Favorite $name',
                              excludeSemantics: true,
                              child: GestureDetector(
                                onTap: onFavorite,
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  margin: const EdgeInsets.all(2),
                                  decoration: BoxDecoration(
                                    color: c.surface,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    (favorite ?? false)
                                        ? Prime29Icons.heart
                                        : Prime29Icons.heart,
                                    size: 18,
                                    color: c.accent,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.all(s.s3),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: context.text.titleS.copyWith(
                            fontSize: 14,
                            height: 18 / 14,
                          ),
                        ),
                      ),
                      SizedBox(height: s.s1),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: s.s2,
                        children: [
                          Text(price, style: context.text.price),
                          if (calories != null)
                            Text(
                              calories!,
                              style: context.text.bodyS.copyWith(
                                color: c.inkMuted,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                      const Spacer(),
                      SizedBox(height: s.s2),
                      if (soldOut)
                        SizedBox(
                          height: 44,
                          child: Center(
                            child: Text(
                              'Sold out today',
                              style: context.text.labelS.copyWith(
                                color: c.inkMuted,
                              ),
                            ),
                          ),
                        )
                      else if (quantity > 0 && onRemove != null)
                        BagStepper(
                          quantity: quantity,
                          onIncrement: onAdd,
                          onDecrement: onRemove!,
                        )
                      else
                        _AddButton(label: 'Add $name', onTap: onAdd),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const new({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: PressScale(
        child: Material(
          color: c.magenta,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: SizedBox(
              height: 44,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Add',
                    style: context.text.label.copyWith(color: c.onMagenta),
                  ),
                  const SizedBox(width: 4),
                  Icon(Prime29Icons.plus, size: 16, color: c.onMagenta),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Plum bag bar above the tab bar: progress toward a goal and
/// "View bag · $x".
class BagBar extends StatelessWidget {
  const new({
    required this.total,
    required this.onTap,
    this.message,
    this.progress,
    this.barKey,
    super.key,
  });

  /// Formatted total, e.g. "$18.40".
  final String total;
  final VoidCallback onTap;

  /// e.g. "Add $3 to get free fries".
  final String? message;

  /// 0–1 progress toward the goal; null hides the meter.
  final double? progress;

  /// Key so `FlyToCart` can find the bag.
  final GlobalKey? barKey;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    final info = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message ?? 'Your bag',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: context.text.bodyS.copyWith(color: c.onPlum),
        ),
        if (progress != null) ...[
          SizedBox(height: s.s2),
          ClipRRect(
            borderRadius: context.radius.rFull,
            child: LinearProgressIndicator(
              value: progress!.clamp(0, 1),
              minHeight: 5,
              backgroundColor: c.onPlum.withValues(alpha: 0.22),
              color: c.accent,
            ),
          ),
        ],
      ],
    );
    final button = Semantics(
      button: true,
      label: 'View bag, $total',
      excludeSemantics: true,
      child: PressScale(
        child: Material(
          color: c.magenta,
          shape: const StadiumBorder(),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onTap,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: s.s4, vertical: s.s3),
              child: Text(
                'View bag · $total',
                style: context.text.label.copyWith(color: c.onMagenta),
              ),
            ),
          ),
        ),
      ),
    );
    return Container(
      key: barKey,
      margin: EdgeInsets.fromLTRB(s.s3, 0, s.s3, s.s2),
      padding: EdgeInsets.fromLTRB(s.s4, s.s3, s.s3, s.s3),
      decoration: BoxDecoration(
        color: c.plum,
        borderRadius: BorderRadius.circular(22),
        boxShadow: context.elevation.e1,
      ),
      // Stack the button under the message when it would squeeze the
      // message (large text sizes, narrow screens).
      child: LayoutBuilder(
        builder: (context, box) {
          final label = TextPainter(
            text: TextSpan(
              text: 'View bag · $total',
              style: context.text.label,
            ),
            textScaler: MediaQuery.textScalerOf(context),
            textDirection: TextDirection.ltr,
            maxLines: 1,
          )..layout();
          final buttonWidth = label.width + s.s4 * 2;
          label.dispose();
          final stacked = box.maxWidth - buttonWidth - s.s3 < 120;
          return stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    info,
                    SizedBox(height: s.s3),
                    button,
                  ],
                )
              : Row(
                  children: [
                    Expanded(child: info),
                    SizedBox(width: s.s3),
                    button,
                  ],
                );
        },
      ),
    );
  }
}

/// Pill toggle group ("Counter / Curbside / Drive-thru", tips).
/// Selected = blush fill, accent text and border.
class Chooser<T> extends StatelessWidget {
  const new({
    required this.options,
    required this.selected,
    required this.onSelected,
    required this.labelOf,
    super.key,
  });

  final List<T> options;
  final T? selected;
  final ValueChanged<T> onSelected;
  final String Function(T) labelOf;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    return Wrap(
      spacing: s.s2,
      runSpacing: s.s2,
      children: [
        for (final o in options)
          Semantics(
            button: true,
            selected: o == selected,
            label: labelOf(o),
            excludeSemantics: true,
            child: GestureDetector(
              onTap: () => onSelected(o),
              child: AnimatedContainer(
                duration: context.reduceMotion
                    ? Duration.zero
                    : context.motion.quick.duration,
                constraints: BoxConstraints(minHeight: s.touchTarget - 4),
                padding: EdgeInsets.symmetric(horizontal: s.s4),
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: o == selected ? c.blush : c.surface,
                  shape: StadiumBorder(
                    side: BorderSide(
                      color: o == selected ? c.accent : c.line,
                      width: o == selected ? 1.5 : 1,
                    ),
                  ),
                ),
                child: Text(
                  labelOf(o),
                  style: context.text.label.copyWith(
                    color: o == selected ? c.accent : c.ink,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// White rounded box with a hairline: the design's `.box`.
class Box extends StatelessWidget {
  const new({required this.child, this.padding, this.color, super.key});

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return Container(
      padding: padding ?? EdgeInsets.all(context.space.s4),
      decoration: BoxDecoration(
        color: color ?? c.surface,
        borderRadius: context.radius.rM,
        border: color == null ? Border.all(color: c.line) : null,
        boxShadow: color == null ? context.elevation.e1 : null,
      ),
      child: child,
    );
  }
}

/// The design's sort sheet: a title and one tappable row per option, the
/// current one checked. Returns the picked option.
Future<T?> showChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<T> options,
  required T selected,
  required String Function(T) labelOf,
}) {
  return showPrime29Sheet<T>(
    context,
    builder: (context) {
      final c = context.tokens;
      final s = context.space;
      return SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(s.s4, 0, s.s4, s.s4),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(title, style: context.text.titleM),
              ),
              SizedBox(height: s.s2),
              for (final o in options)
                Semantics(
                  button: true,
                  selected: o == selected,
                  label: labelOf(o),
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: context.radius.rS,
                    onTap: () => Navigator.of(context).pop(o),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: s.touchTarget + 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              labelOf(o),
                              style: context.text.bodyM.copyWith(
                                color: o == selected ? c.accent : c.ink,
                                fontWeight: o == selected
                                    ? FontWeight.w800
                                    : FontWeight.w600,
                              ),
                            ),
                          ),
                          if (o == selected)
                            Icon(Prime29Icons.check, color: c.accent),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
