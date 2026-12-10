import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';

/// Signature motion #1: tappables scale to 0.97 over `instant` while pressed.
/// Under reduce-motion the scale is skipped.
class PressScale extends StatefulWidget {
  const new({required this.child, this.enabled = true, super.key});

  final Widget child;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _pressed = false;

  void _set(bool value) {
    if (!widget.enabled || _pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final motion = context.motion;
    final scale = _pressed && !context.reduceMotion ? motion.pressScale : 1.0;
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: scale,
        duration: motion.instant.duration,
        curve: motion.instant.curve,
        child: widget.child,
      ),
    );
  }
}
