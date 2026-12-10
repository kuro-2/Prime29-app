import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';

/// Animates between integer values (prices in cents, points) by rolling the
/// number. [format] turns the current value into text, e.g.
/// `Money(v).format()`.
///
/// Under reduce-motion the new value is shown immediately.
class RollingNumber extends StatelessWidget {
  const new({
    required this.value,
    required this.format,
    this.style,
    this.semanticsLabel,
    super.key,
  });

  final int value;
  final String Function(int value) format;
  final TextStyle? style;
  final String? semanticsLabel;

  @override
  Widget build(BuildContext context) {
    final motion = context.motion;
    final text = Semantics(
      label: semanticsLabel ?? format(value),
      excludeSemantics: true,
      child: const SizedBox.shrink(),
    );
    if (context.reduceMotion) {
      return Stack(
        children: [
          text,
          Text(format(value), style: style),
        ],
      );
    }
    return Stack(
      children: [
        text,
        ExcludeSemantics(
          child: TweenAnimationBuilder<double>(
            tween: Tween(end: value.toDouble()),
            duration: motion.base.duration,
            curve: motion.base.curve,
            builder: (context, v, _) => Text(format(v.round()), style: style),
          ),
        ),
      ],
    );
  }
}
