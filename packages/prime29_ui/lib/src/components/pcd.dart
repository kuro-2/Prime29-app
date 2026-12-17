import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/icons/prime29_icons.dart';
import 'package:prime29_ui/src/motion/press_scale.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';
import 'package:prime29_ui/src/tokens/motion.dart';
import 'package:qr/qr.dart';

/// Brand marks bundled with the design system (Prime Concepts Detroit
/// project export).
abstract final class PcdAssets {
  static const package = 'prime29_ui';
  static const logo = 'assets/brand/pcd_logo.png';
  static const theCut = 'assets/brand/the_cut.png';
  static const prima = 'assets/brand/prima.png';
  static const primeEdit = 'assets/brand/prime_edit.png';
}

/// A bundled brand mark at [height], decoded at the size it is drawn.
class BrandMark extends StatelessWidget {
  const new(this.asset, {this.height, this.width, this.label, super.key});

  final String asset;
  final double? height;
  final double? width;

  /// Null = decorative.
  final String? label;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final image = Image.asset(
      asset,
      package: PcdAssets.package,
      height: height,
      width: width,
      fit: BoxFit.contain,
      cacheHeight: height == null ? null : (height! * dpr).ceil(),
      cacheWidth: height == null && width != null
          ? (width! * dpr).ceil()
          : null,
    );
    return label == null
        ? ExcludeSemantics(child: image)
        : Semantics(image: true, label: label, child: image);
  }
}

/// Spaced caps over a section ("POPULAR ITEMS"), muted unless [color].
class Kicker extends StatelessWidget {
  const new(this.text, {this.color, this.spacing = 3, super.key});

  final String text;
  final Color? color;
  final double spacing;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(
      text.toUpperCase(),
      style: context.text.kicker.copyWith(
        color: color ?? context.tokens.inkMuted,
        letterSpacing: spacing,
      ),
    ),
  );
}

/// Title with the signature red full stop: "Order." Optional muted line
/// under it, a back button before it and a control after it.
class PcdTitle extends StatelessWidget {
  const new(
    this.title, {
    this.subtitle,
    this.onBack,
    this.trailing,
    this.large = true,
    super.key,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onBack;
  final Widget? trailing;

  /// 24 (page) vs 22 (sub-page) px.
  final bool large;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final style = large ? t.displayS : t.displayS.copyWith(fontSize: 22);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (onBack != null) ...[
          PcdBackButton(onPressed: onBack!),
          SizedBox(width: context.space.s3),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Semantics(
                header: true,
                label: title,
                excludeSemantics: true,
                child: Text.rich(
                  TextSpan(
                    text: title,
                    children: [
                      TextSpan(
                        text: '.',
                        style: TextStyle(color: c.red),
                      ),
                    ],
                  ),
                  style: style,
                ),
              ),
              if (subtitle != null) ...[
                SizedBox(height: context.space.s1 / 2),
                Text(
                  subtitle!,
                  style: t.label.copyWith(
                    fontWeight: FontWeight.w400,
                    color: c.inkMuted,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (trailing != null) ...[SizedBox(width: context.space.s3), trailing!],
      ],
    );
  }
}

/// 40 px bordered circle with a chevron.
class PcdBackButton extends StatelessWidget {
  const new({required this.onPressed, this.onMedia = false, super.key});

  final VoidCallback onPressed;

  /// Over photos: translucent fill so it stays visible.
  final bool onMedia;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return Semantics(
      button: true,
      label: MaterialLocalizations.of(context).backButtonTooltip,
      excludeSemantics: true,
      child: PressScale(
        child: Material(
          color: onMedia ? c.paper.withValues(alpha: 0.72) : Colors.transparent,
          shape: CircleBorder(side: BorderSide(color: c.lineStrong)),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            // 40 px visual, 48 px target.
            child: Padding(
              padding: EdgeInsets.all(context.space.s1),
              child: SizedBox.square(
                dimension: 32,
                child: Icon(Prime29Icons.chevronLeft, size: 18, color: c.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// "CONCIERGE" pill with Prima's portrait.
class ConciergeButton extends StatelessWidget {
  const new({
    required this.onPressed,
    this.onMedia = false,
    this.label = 'Concierge',
    super.key,
  });

  final VoidCallback onPressed;

  /// Over video: lighter border, translucent fill.
  final bool onMedia;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      child: PressScale(
        child: Material(
          color: onMedia ? c.paper.withValues(alpha: 0.45) : Colors.transparent,
          shape: StadiumBorder(
            side: BorderSide(
              color: onMedia ? c.ink.withValues(alpha: 0.5) : c.lineStrong,
            ),
          ),
          child: InkWell(
            customBorder: const StadiumBorder(),
            onTap: onPressed,
            child: SizedBox(
              height: 44,
              child: Padding(
                padding: EdgeInsets.only(left: 5, right: context.space.s4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: c.ink.withValues(alpha: 0.35),
                        ),
                      ),
                      child: ClipOval(
                        child: Image.asset(
                          PcdAssets.prima,
                          package: PcdAssets.package,
                          width: 32,
                          height: 32,
                          fit: BoxFit.cover,
                          cacheWidth:
                              (32 * MediaQuery.devicePixelRatioOf(context))
                                  .ceil(),
                        ),
                      ),
                    ),
                    SizedBox(width: context.space.s2),
                    Text(
                      label.toUpperCase(),
                      style: context.text.labelS.copyWith(
                        fontSize: 12,
                        letterSpacing: 1,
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

/// 44 px bordered circle holding an icon or initials (wallet, profile).
class CircleAction extends StatelessWidget {
  const new({
    required this.onPressed,
    required this.semanticLabel,
    this.icon,
    this.initials,
    this.onMedia = false,
    super.key,
  });

  final VoidCallback onPressed;
  final String semanticLabel;
  final IconData? icon;
  final String? initials;
  final bool onMedia;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      child: PressScale(
        child: Material(
          color: onMedia ? c.paper.withValues(alpha: 0.35) : Colors.transparent,
          shape: CircleBorder(
            side: BorderSide(
              color: onMedia ? c.ink.withValues(alpha: 0.5) : c.lineStrong,
            ),
          ),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onPressed,
            child: SizedBox.square(
              dimension: 44,
              child: Center(
                child: initials != null
                    ? Text(initials!, style: context.text.label)
                    : Icon(icon, size: 20, color: c.ink),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Card: `surface`, 1 px border, radius 16.
class PcdCard extends StatelessWidget {
  const new({
    required this.child,
    this.padding,
    this.onTap,
    this.color,
    this.borderColor,
    this.radius,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? color;
  final Color? borderColor;
  final BorderRadius? radius;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final r = radius ?? context.radius.rM;
    final body = Padding(
      padding: padding ?? EdgeInsets.all(context.space.s3 + 2),
      child: child,
    );
    return Material(
      color: color ?? c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: r,
        side: BorderSide(color: borderColor ?? c.lineStrong),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? body
          : InkWell(onTap: onTap, borderRadius: r, child: body),
    );
  }
}

/// The design's black panel with fine vertical stripes (ETA, Prime Order,
/// newsletter, member card). Painted once and cached.
class StripePanel extends StatelessWidget {
  const new({
    required this.child,
    this.padding,
    this.radius,
    this.borderColor,
    this.stripe = 9,
    super.key,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final BorderRadius? radius;
  final Color? borderColor;

  /// Distance between stripes.
  final double stripe;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final r = radius ?? BorderRadius.circular(context.radius.m + 2);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.deep,
        borderRadius: r,
        border: Border.all(color: borderColor ?? c.lineStrong),
      ),
      child: ClipRRect(
        borderRadius: r,
        child: CustomPaint(
          painter: StripePainter(
            color: c.ink.withValues(alpha: 0.04),
            gap: stripe,
          ),
          child: Padding(
            padding: padding ?? EdgeInsets.all(context.space.s4 + 2),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Vertical 2 px stripes every [gap] px.
class StripePainter extends CustomPainter {
  const new({required this.color, this.gap = 9, this.width = 2});

  final Color color;
  final double gap;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    for (var x = 0.0; x < size.width; x += gap) {
      canvas.drawRect(Rect.fromLTWH(x, 0, width, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(StripePainter old) =>
      old.color != color || old.gap != gap || old.width != width;
}

/// Thin red progress bar (5 px) on a dark track.
class RedProgress extends StatelessWidget {
  const new({required this.value, this.height = 5, this.track, super.key});

  /// 0–1.
  final double value;
  final double height;
  final Color? track;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final v = value.clamp(0.0, 1.0);
    return Semantics(
      value: '${(v * 100).round()}%',
      child: ClipRRect(
        borderRadius: context.radius.rFull,
        child: SizedBox(
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: [
              ColoredBox(color: track ?? c.lineStrong),
              FractionallySizedBox(
                alignment: AlignmentDirectional.centerStart,
                widthFactor: v,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: c.red,
                    borderRadius: context.radius.rFull,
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

/// "Subtotal ........ $43.00" row with a rule under it.
class DetailRow extends StatelessWidget {
  const new(
    this.label,
    this.value, {
    this.last = false,
    this.strong = false,
    this.valueColor,
    super.key,
  });

  final String label;
  final String value;
  final bool last;

  /// Total line: 17 px bold, no muted label.
  final bool strong;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final t = context.text;
    final labelStyle = strong
        ? t.titleM.copyWith(fontWeight: FontWeight.w700)
        : t.bodyM.copyWith(color: c.inkMuted);
    final valueStyle = strong
        ? t.titleM.copyWith(
            fontWeight: FontWeight.w700,
            fontFeatures: t.price.fontFeatures,
          )
        : t.bodyM.copyWith(
            fontWeight: FontWeight.w600,
            color: valueColor,
            fontFeatures: t.price.fontFeatures,
          );
    return Container(
      padding: EdgeInsets.symmetric(vertical: strong ? 12 : 9),
      decoration: BoxDecoration(
        border: last || strong
            ? null
            : Border(bottom: BorderSide(color: c.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: labelStyle)),
          SizedBox(width: context.space.s3),
          Flexible(
            child: Text(value, style: valueStyle, textAlign: TextAlign.end),
          ),
        ],
      ),
    );
  }
}

/// The design's toggle: 44×26 track, light when on.
class PcdSwitch extends StatelessWidget {
  const new({
    required this.value,
    required this.onChanged,
    required this.label,
    this.subtitle,
    super.key,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String label;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final duration = context.reduceMotion
        ? Duration.zero
        : context.motion.quick.duration;
    return Semantics(
      toggled: value,
      label: label,
      hint: subtitle,
      excludeSemantics: true,
      child: InkWell(
        onTap: () {
          Prime29Haptics.selection();
          onChanged(!value);
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: context.text.bodyM),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: context.text.bodyS.copyWith(color: c.inkMuted),
                      ),
                  ],
                ),
              ),
              SizedBox(width: context.space.s3),
              AnimatedContainer(
                duration: duration,
                width: 44,
                height: 26,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: value ? c.tomato : c.lineStrong,
                  borderRadius: context.radius.rFull,
                ),
                child: AnimatedAlign(
                  duration: duration,
                  alignment: value
                      ? AlignmentDirectional.centerEnd
                      : AlignmentDirectional.centerStart,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: value ? c.onTomato : c.inkMuted,
                    ),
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

/// A horizontal or wrapping row of [ChoicePill]s.
class PillChoices<T> extends StatelessWidget {
  const new({
    required this.options,
    required this.selected,
    required this.onSelected,
    required this.labelOf,
    this.scroll = false,
    this.padding = EdgeInsets.zero,
    super.key,
  });

  final List<T> options;
  final Set<T> selected;
  final ValueChanged<T> onSelected;
  final String Function(T) labelOf;

  /// One scrolling line instead of wrapping.
  final bool scroll;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final gap = context.space.s2;
    final pills = [
      for (final o in options)
        ChoicePill(
          label: labelOf(o),
          selected: selected.contains(o),
          onTap: () => onSelected(o),
        ),
    ];
    if (!scroll) {
      return Padding(
        padding: padding,
        child: Wrap(spacing: gap, runSpacing: gap, children: pills),
      );
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: padding,
      child: Row(
        children: [
          for (var i = 0; i < pills.length; i++) ...[
            if (i > 0) SizedBox(width: gap),
            pills[i],
          ],
        ],
      ),
    );
  }
}

/// One choice pill: light fill when selected, outlined otherwise.
class ChoicePill extends StatelessWidget {
  const new({
    required this.label,
    required this.selected,
    required this.onTap,
    this.height = 38,
    this.square = false,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final double height;

  /// 12 px corners instead of a pill (time slots, amounts).
  final bool square;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final shape = square
        ? RoundedRectangleBorder(
            borderRadius: context.radius.rS,
            side: BorderSide(color: selected ? c.tomato : c.lineStrong),
          )
        : StadiumBorder(
            side: BorderSide(color: selected ? c.tomato : c.lineStrong),
          );
    return Semantics(
      selected: selected,
      button: true,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? c.tomato : Colors.transparent,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: () {
            Prime29Haptics.selection();
            onTap();
          },
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: context.space.s4 - 2,
                vertical: context.space.s2,
              ),
              child: Center(
                widthFactor: 1,
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: context.text.label.copyWith(
                    fontWeight: square ? FontWeight.w600 : FontWeight.w500,
                    color: selected ? c.onTomato : c.ink,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Small caps tag ("CONFIRMED", "UPCOMING"): light pill or bare text.
class StatusTag extends StatelessWidget {
  const new(this.label, {this.filled = true, this.color, super.key});

  final String label;
  final bool filled;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final style = context.text.labelS.copyWith(
      fontSize: 10,
      fontWeight: FontWeight.w700,
      letterSpacing: 1,
      color: filled ? c.onTomato : (color ?? c.ink),
    );
    final text = Text(label.toUpperCase(), style: style);
    if (!filled) return text;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color ?? c.tomato,
        borderRadius: context.radius.rFull,
      ),
      child: text,
    );
  }
}

/// Initials in a dark circle ("RM").
class InitialsAvatar extends StatelessWidget {
  const new(this.name, {this.size = 40, super.key});

  final String name;
  final double size;

  static String initialsOf(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    if (parts.isEmpty) return '';
    final first = parts.first.characters.first;
    final last = parts.length > 1 ? parts.last.characters.first : '';
    return (first + last).toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: c.tomatoTint,
          border: size > 48 ? Border.all(color: c.lineStrong) : null,
        ),
        child: Text(
          initialsOf(name),
          style: context.text.label.copyWith(fontSize: size * 0.32),
        ),
      ),
    );
  }
}

/// Dashed outline box (empty states, the wallet hint).
class DashedBox extends StatelessWidget {
  const new({required this.child, this.padding, super.key});

  final Widget child;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _DashedPainter(
      color: context.tokens.lineStrong,
      radius: context.radius.m,
    ),
    child: Padding(
      padding: padding ?? EdgeInsets.all(context.space.s4),
      child: child,
    ),
  );
}

class _DashedPainter extends CustomPainter {
  const new({required this.color, required this.radius});

  final Color color;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & size,
          Radius.circular(radius),
        ).deflate(0.5),
      );
    for (final metric in path.computeMetrics()) {
      for (var d = 0.0; d < metric.length; d += 7) {
        canvas.drawPath(metric.extractPath(d, d + 4), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_DashedPainter old) =>
      old.color != color || old.radius != radius;
}

/// 64 px light circle with a check (booked, paid, sent).
class SuccessMark extends StatelessWidget {
  const new({this.size = 64, super.key});

  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: c.tomato),
        child: Icon(Prime29Icons.check, color: c.onTomato, size: size * 0.4),
      ),
    );
  }
}

/// A real QR code for [data], dark modules on a light tile.
class MemberCode extends StatelessWidget {
  const new({
    required this.data,
    required this.size,
    this.semanticLabel = 'Member code',
    super.key,
  });

  final String data;
  final double size;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: semanticLabel,
    child: RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _QrPainter(data: data, color: context.tokens.onTomato),
      ),
    ),
  );
}

class _QrPainter extends CustomPainter {
  new({required this.data, required this.color})
    : _image = QrImage(
        QrCode.fromData(data: data, errorCorrectLevel: QrErrorCorrectLevel.M),
      );

  final String data;
  final Color color;
  final QrImage _image;

  @override
  void paint(Canvas canvas, Size size) {
    final n = _image.moduleCount;
    final cell = size.width / n;
    final paint = Paint()..color = color;
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (_image.isDark(y, x)) {
          canvas.drawRect(
            Rect.fromLTWH(x * cell, y * cell, cell + 0.3, cell + 0.3),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.data != data || old.color != color;
}

/// Glass-like strip over video: translucent dark, light border. No blur
/// (blur over video is costly on older phones).
class MediaStrip extends StatelessWidget {
  const new({required this.child, this.onTap, this.label, super.key});

  final Widget child;
  final VoidCallback? onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final r = context.radius.rM;
    return Semantics(
      button: onTap != null,
      label: label,
      child: Material(
        color: c.deep.withValues(alpha: 0.62),
        shape: RoundedRectangleBorder(
          borderRadius: r,
          side: BorderSide(color: c.ink.withValues(alpha: 0.22)),
        ),
        child: InkWell(
          borderRadius: r,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Story-style progress bars at the top of the home reel.
class ReelBars extends StatelessWidget {
  const new({
    required this.count,
    required this.index,
    required this.progress,
    super.key,
  });

  final int count;
  final int index;

  /// 0–1 of the current slide.
  final Animation<double> progress;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return ExcludeSemantics(
      child: Row(
        children: [
          for (var i = 0; i < count; i++) ...[
            if (i > 0) const SizedBox(width: 4),
            Expanded(
              child: ClipRRect(
                borderRadius: context.radius.rFull,
                child: SizedBox(
                  height: 3,
                  child: ColoredBox(
                    color: c.ink.withValues(alpha: 0.35),
                    child: i == index
                        ? AnimatedBuilder(
                            animation: progress,
                            builder: (context, _) => FractionallySizedBox(
                              alignment: AlignmentDirectional.centerStart,
                              widthFactor: progress.value,
                              child: ColoredBox(color: c.tomatoPressed),
                            ),
                          )
                        : FractionallySizedBox(
                            alignment: AlignmentDirectional.centerStart,
                            widthFactor: i < index ? 1 : 0,
                            child: ColoredBox(color: c.tomatoPressed),
                          ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// One step of the vertical order timeline: dot, title, time line.
class TimelineStep extends StatelessWidget {
  const new({
    required this.title,
    required this.detail,
    required this.state,
    super.key,
  });

  final String title;
  final String detail;

  /// complete = white dot, editing = current (red), indexed = ahead.
  final StepState state;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final done = state == StepState.complete;
    final now = state == StepState.editing;
    final dot = now ? c.red : (done ? c.ink : Colors.transparent);
    final ring = now ? c.red : (done ? c.ink : c.inkSubtle);
    return Semantics(
      label: '$title, $detail${now ? ', current' : ''}',
      excludeSemantics: true,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dot,
                border: Border.all(color: ring, width: 2),
              ),
            ),
          ),
          SizedBox(width: context.space.s3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: context.text.titleS.copyWith(
                    color: done || now ? c.ink : c.inkMuted,
                  ),
                ),
                Text(
                  detail,
                  style: context.text.bodyS.copyWith(color: c.inkMuted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom navigation of the design: five items on #111111, the last one a
/// red "C" tile for The Cut.
class PcdNavBar extends StatelessWidget {
  const new({
    required this.items,
    required this.index,
    required this.onSelect,
    super.key,
  });

  final List<PcdNavItem> items;
  final int index;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: c.bar,
        border: Border(top: BorderSide(color: c.line)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(6, 8, 6, bottom > 0 ? bottom : 10),
        child: Row(
          children: [
            for (var i = 0; i < items.length; i++)
              Expanded(
                child: _NavButton(
                  item: items[i],
                  selected: i == index,
                  onTap: () => onSelect(i),
                  color: i == index ? c.ink : c.inkMuted,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// One [PcdNavBar] entry. [cutTile] draws the red "C" square.
class PcdNavItem {
  const new({
    required this.label,
    this.icon,
    this.cutTile = false,
    this.badge,
    this.trailingIcon,
  });

  final String label;
  final IconData? icon;
  final bool cutTile;

  /// Small count over the icon.
  final int? badge;

  /// Tiny mark after the label (member diamond).
  final IconData? trailingIcon;
}

class _NavButton extends StatelessWidget {
  const new({
    required this.item,
    required this.selected,
    required this.onTap,
    required this.color,
  });

  final PcdNavItem item;
  final bool selected;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final icon = item.cutTile
        ? Container(
            width: 22,
            height: 22,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.red,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text(
              'C',
              style: context.text.labelS.copyWith(
                fontWeight: FontWeight.w700,
                color: c.tomatoPressed,
              ),
            ),
          )
        : Icon(item.icon, size: 22, color: color);
    return Semantics(
      selected: selected,
      button: true,
      label: item.badge == null || item.badge == 0
          ? item.label
          : '${item.label}, ${item.badge}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () {
          if (!selected) Prime29Haptics.selection();
          onTap();
        },
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 24,
                child: Badge(
                  isLabelVisible: (item.badge ?? 0) > 0,
                  backgroundColor: c.red,
                  textColor: c.tomatoPressed,
                  label: Text('${item.badge ?? 0}'),
                  child: icon,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.labelS.copyWith(
                        fontWeight: selected
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: color,
                      ),
                    ),
                  ),
                  if (item.trailingIcon != null) ...[
                    const SizedBox(width: 3),
                    Icon(item.trailingIcon, size: 9, color: color),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A sub-page of the design: back button, title with the red stop, content
/// padded 20 and scrolling, and an optional pinned action at the bottom.
class PcdPage extends StatelessWidget {
  const new({
    required this.title,
    required this.children,
    this.subtitle,
    this.trailing,
    this.bottom,
    this.onBack,
    this.showBack = true,
    this.controller,
    super.key,
  });

  final String title;
  final String? subtitle;
  final Widget? trailing;
  final List<Widget> children;

  /// Pinned under the content (e.g. "CONFIRM RESERVATION").
  final Widget? bottom;
  final VoidCallback? onBack;
  final bool showBack;
  final ScrollController? controller;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    return Scaffold(
      body: SafeArea(
        bottom: bottom == null,
        child: ListView(
          controller: controller,
          padding: EdgeInsets.fromLTRB(
            s.screenPhone,
            s.s3,
            s.screenPhone,
            s.s8,
          ),
          children: [
            PcdTitle(
              title,
              subtitle: subtitle,
              trailing: trailing,
              large: !showBack,
              onBack: showBack
                  ? (onBack ?? () => Navigator.of(context).maybePop())
                  : null,
            ),
            SizedBox(height: s.s6),
            ...children,
          ],
        ),
      ),
      bottomNavigationBar: bottom == null ? null : PcdBottomBar(child: bottom!),
    );
  }
}

/// The pinned action area under a page: paper, hairline on top, safe area.
class PcdBottomBar extends StatelessWidget {
  const new({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final s = context.space;
    final inset = MediaQuery.paddingOf(context).bottom;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.tokens.paper,
        border: Border(top: BorderSide(color: context.tokens.line)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          s.screenPhone,
          s.s3,
          s.screenPhone,
          inset > 0 ? inset : s.s3,
        ),
        child: child,
      ),
    );
  }
}

/// A bundled photo that fills its box, decoded no larger than it is drawn
/// (keeps memory low on phones). [shade] darkens the bottom for text.
class CoverImage extends StatelessWidget {
  const new(
    this.asset, {
    this.height,
    this.radius,
    this.semanticLabel,
    this.shade = false,
    this.alignment = Alignment.center,
    super.key,
  });

  final String asset;
  final double? height;
  final BorderRadius? radius;

  /// Null = decorative.
  final String? semanticLabel;
  final bool shade;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final dpr = MediaQuery.devicePixelRatioOf(context);
    Widget image = LayoutBuilder(
      builder: (context, box) {
        final w = box.maxWidth.isFinite
            ? box.maxWidth
            : MediaQuery.sizeOf(context).width;
        return Image.asset(
          asset,
          width: double.infinity,
          height: height ?? (box.maxHeight.isFinite ? box.maxHeight : null),
          fit: BoxFit.cover,
          alignment: alignment,
          cacheWidth: (w * dpr).round().clamp(64, 1400),
          gaplessPlayback: true,
          excludeFromSemantics: semanticLabel == null,
          semanticLabel: semanticLabel,
          errorBuilder: (context, error, stack) => ColoredBox(color: c.surface),
        );
      },
    );
    if (shade) {
      image = Stack(
        fit: StackFit.passthrough,
        children: [
          image,
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    c.deep.withValues(alpha: 0),
                    c.deep.withValues(alpha: 0.88),
                  ],
                  stops: const [0.35, 1],
                ),
              ),
            ),
          ),
        ],
      );
    }
    final sized = height == null
        ? image
        : SizedBox(height: height, width: double.infinity, child: image);
    return radius == null
        ? sized
        : ClipRRect(borderRadius: radius!, child: sized);
  }
}

/// A form field in the design's style: small caps label over an outlined
/// box.
class PcdField extends StatelessWidget {
  const new({
    required this.label,
    this.controller,
    this.hint,
    this.keyboardType,
    this.maxLines = 1,
    this.obscure = false,
    this.onChanged,
    this.autofillHints,
    this.textCapitalization = TextCapitalization.none,
    this.textInputAction,
    this.initialValue,
    this.enabled = true,
    super.key,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final TextInputType? keyboardType;
  final int maxLines;
  final bool obscure;
  final ValueChanged<String>? onChanged;
  final Iterable<String>? autofillHints;
  final TextCapitalization textCapitalization;
  final TextInputAction? textInputAction;
  final String? initialValue;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Kicker(label, spacing: 1.6),
      SizedBox(height: context.space.s2),
      TextFormField(
        controller: controller,
        initialValue: controller == null ? initialValue : null,
        keyboardType: keyboardType,
        maxLines: maxLines,
        minLines: 1,
        obscureText: obscure,
        onChanged: onChanged,
        enabled: enabled,
        autofillHints: autofillHints,
        textCapitalization: textCapitalization,
        textInputAction: textInputAction,
        style: context.text.bodyL,
        decoration: InputDecoration(hintText: hint),
      ),
    ],
  );
}

/// A compact pill action ("RESERVE", "ORDER", "MY CHECK"): light fill with
/// dark caps, or outlined when [outlined].
class PillButton extends StatelessWidget {
  const new({
    required this.label,
    required this.onPressed,
    this.height = 46,
    this.outlined = false,
    this.icon,
    this.expand = false,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;
  final double height;
  final bool outlined;
  final IconData? icon;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final enabled = onPressed != null;
    final fg = outlined ? c.ink : (enabled ? c.onTomato : c.inkSubtle);
    final shape = StadiumBorder(
      side: outlined ? BorderSide(color: c.lineStrong) : BorderSide.none,
    );
    final style = context.text.caps.copyWith(
      color: fg,
      fontSize: height < 40 ? 11 : 13,
      letterSpacing: 1,
    );
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      excludeSemantics: true,
      child: PressScale(
        enabled: enabled,
        child: Material(
          color: outlined
              ? Colors.transparent
              : (enabled ? c.tomato : c.lineStrong),
          shape: shape,
          child: InkWell(
            customBorder: shape,
            onTap: onPressed == null
                ? null
                : () {
                    Prime29Haptics.selection();
                    onPressed!();
                  },
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: height,
                minWidth: expand ? double.infinity : 0,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: height < 40 ? 14 : 22,
                ),
                child: Row(
                  mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (icon != null) ...[
                      Icon(icon, size: 16, color: fg),
                      const SizedBox(width: 6),
                    ],
                    Flexible(
                      child: Text(
                        label.toUpperCase(),
                        style: style,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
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

/// Arc gauge for points toward the next credit: red arc on a faint track,
/// [child] (the number) in the middle.
class PointsGauge extends StatelessWidget {
  const new({
    required this.value,
    this.width = 200,
    this.height = 150,
    this.child,
    super.key,
  });

  /// 0–1.
  final double value;
  final double width;
  final double height;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return SizedBox(
      width: width,
      height: height,
      child: RepaintBoundary(
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: value.clamp(0, 1)),
          duration: context.reduceMotion
              ? Duration.zero
              : context.motion.gentle.duration,
          curve: context.motion.gentle.curve,
          builder: (context, v, child) => CustomPaint(
            painter: _GaugePainter(
              value: v,
              color: c.red,
              track: c.ink.withValues(alpha: 0.14),
            ),
            child: child,
          ),
          child: child,
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  const new({required this.value, required this.color, required this.track});

  final double value;
  final Color color;
  final Color track;

  static const double _sweep = math.pi * 4 / 3;
  static const double _start = math.pi * 5 / 6;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 10.0;
    final r = math.min(size.width / 2, size.height * 0.62) - stroke;
    final center = Offset(size.width / 2, r + stroke);
    final rect = Rect.fromCircle(center: center, radius: r);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round
      ..color = track;
    canvas.drawArc(rect, _start, _sweep, false, paint);
    if (value > 0) {
      canvas.drawArc(rect, _start, _sweep * value, false, paint..color = color);
    }
  }

  @override
  bool shouldRepaint(_GaugePainter old) =>
      old.value != value || old.color != color || old.track != track;
}
