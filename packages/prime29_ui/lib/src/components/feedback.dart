import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/components/buttons.dart';
import 'package:prime29_ui/src/icons/prime29_icons.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';

/// Tone for banners, badges and tags.
enum Tone { neutral, info, success, warning, error, accent, rewards }

extension on Tone {
  (Color bg, Color fg, IconData? icon) colors(BuildContext context) {
    final c = context.tokens;
    return switch (this) {
      Tone.neutral => (c.surfaceSunken, c.ink, null),
      Tone.info => (c.skyTint, c.ink, Prime29Icons.info),
      Tone.success => (c.basilTint, c.ink, Prime29Icons.checkCircle),
      Tone.warning => (c.saffronTint, c.ink, Prime29Icons.warning),
      Tone.error => (c.chiliTint, c.ink, Prime29Icons.error),
      Tone.accent => (c.tomatoTint, c.ink, null),
      Tone.rewards => (c.saffronTint, c.ink, Prime29Icons.coins),
    };
  }
}

/// Small rounded label (`rXs`, `labelS`): "Popular", "New", "Spicy".
/// Sentence case, never ALL CAPS.
class Prime29Tag extends StatelessWidget {
  const new({
    required this.label,
    this.tone = Tone.neutral,
    this.icon,
    super.key,
  });

  final String label;
  final Tone tone;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, _) = tone.colors(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.space.s2,
        vertical: context.space.s1 / 2,
      ),
      decoration: BoxDecoration(color: bg, borderRadius: context.radius.rXs),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: fg),
            SizedBox(width: context.space.s1),
          ],
          Text(label, style: context.text.labelS.copyWith(color: fg)),
        ],
      ),
    );
  }
}

/// Count badge (cart count) — `rFull`, tomato fill.
class Prime29Badge extends StatelessWidget {
  const new({required this.count, super.key});

  final int count;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return Container(
      constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
      padding: EdgeInsets.symmetric(horizontal: context.space.s1 + 2),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: c.tomato,
        borderRadius: context.radius.rFull,
      ),
      child: Text(
        '$count',
        style: context.text.labelS.copyWith(color: c.onTomato),
      ),
    );
  }
}

/// Info / success / warning / error banner with tinted background, icon and
/// optional action. Colour is never the only signal.
class InfoBanner extends StatelessWidget {
  const new({
    required this.message,
    this.title,
    this.tone = Tone.info,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String? title;
  final String message;
  final Tone tone;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = tone.colors(context);
    return Semantics(
      container: true,
      liveRegion: tone == Tone.error,
      child: Container(
        padding: EdgeInsets.all(context.space.s4),
        decoration: BoxDecoration(color: bg, borderRadius: context.radius.rM),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 20, color: fg),
              SizedBox(width: context.space.s3),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (title != null)
                    Text(
                      title!,
                      style: context.text.titleS.copyWith(color: fg),
                    ),
                  Text(message, style: context.text.bodyM.copyWith(color: fg)),
                  if (actionLabel != null && onAction != null)
                    QuietButton(label: actionLabel!, onPressed: onAction),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Illustration + Fraunces headline + one line of body + one action.
class EmptyState extends StatelessWidget {
  const new({
    required this.title,
    required this.message,
    this.icon,
    this.illustration,
    this.actionLabel,
    this.onAction,
    super.key,
  });

  final String title;
  final String message;
  final IconData? icon;
  final Widget? illustration;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return Padding(
      padding: EdgeInsets.all(context.space.s6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (illustration != null)
            ExcludeSemantics(child: illustration)
          else if (icon != null)
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: c.tomatoTint,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 40, color: c.tomato),
            ),
          SizedBox(height: context.space.s5),
          Text(
            title,
            textAlign: TextAlign.center,
            style: context.text.displayS,
          ),
          SizedBox(height: context.space.s2),
          Text(
            message,
            textAlign: TextAlign.center,
            style: context.text.bodyM.copyWith(color: c.inkMuted),
          ),
          if (actionLabel != null && onAction != null) ...[
            SizedBox(height: context.space.s6),
            PrimaryButton(
              label: actionLabel!,
              onPressed: onAction,
              expand: false,
              haptic: false,
            ),
          ],
        ],
      ),
    );
  }
}

/// Loading placeholder with a subtle tonal pulse (no rainbow shimmer).
class Skeleton extends StatefulWidget {
  const new({this.width, this.height = 16, this.radius, super.key});

  final double? width;
  final double height;
  final BorderRadius? radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  AnimationController? _anim;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!context.reduceMotion && _anim == null) {
      _anim = AnimationController(vsync: this, duration: context.motion.breathe)
        ..repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _anim?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final box = Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(
        color: c.surfaceSunken,
        borderRadius: widget.radius ?? context.radius.rXs,
      ),
    );
    final anim = _anim;
    return ExcludeSemantics(
      child: anim == null
          ? box
          : FadeTransition(
              opacity: Tween<double>(begin: 1, end: 0.55).animate(anim),
              child: box,
            ),
    );
  }
}

/// Ink snackbar with optional "Undo". Copy must be specific:
/// "Added Pepperoni Pizza", never "Success!".
void showPrime29Snackbar(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: actionLabel == null
            ? null
            : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
      ),
    );
}

/// 1–5 star rating display or input.
class RatingStars extends StatelessWidget {
  const new({required this.rating, this.onChanged, this.size = 16, super.key});

  /// 0–5, may be fractional for display (rounded to nearest half visually as
  /// full stars).
  final double rating;
  final ValueChanged<int>? onChanged;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final interactive = onChanged != null;
    return Semantics(
      label: 'Rated ${rating.toStringAsFixed(1)} out of 5',
      excludeSemantics: !interactive,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 1; i <= 5; i++)
            if (interactive)
              Semantics(
                button: true,
                selected: i <= rating,
                label: '$i star${i == 1 ? '' : 's'}',
                excludeSemantics: true,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () => onChanged!(i),
                  child: SizedBox.square(
                    dimension: context.space.touchTarget,
                    child: Icon(
                      i <= rating ? Prime29Icons.starFill : Prime29Icons.star,
                      size: size,
                      color: i <= rating ? c.saffron : c.inkSubtle,
                    ),
                  ),
                ),
              )
            else
              Icon(
                i <= rating.round() ? Prime29Icons.starFill : Prime29Icons.star,
                size: size,
                color: i <= rating.round() ? c.saffron : c.line,
              ),
        ],
      ),
    );
  }
}
