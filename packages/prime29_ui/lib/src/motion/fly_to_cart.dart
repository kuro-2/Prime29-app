import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';

/// Signature motion #3: a small thumbnail arcs along a quadratic bezier from
/// `from` to the floating cart bar (`to`) in 450 ms, then disappears.
///
/// Call [FlyToCart.launch] with global positions (e.g. from
/// `RenderBox.localToGlobal`). No-op under reduce-motion.
abstract final class FlyToCart {
  static void launch(
    BuildContext context, {
    required Offset from,
    required Offset to,
    required Widget thumbnail,
    double size = 48,
  }) {
    if (context.reduceMotion) return;
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _FlyingThumb(
        from: from,
        to: to,
        size: size,
        duration: context.motion.flyToCart,
        onDone: () => entry.remove(),
        child: thumbnail,
      ),
    );
    overlay.insert(entry);
  }
}

class _FlyingThumb extends StatefulWidget {
  const new({
    required this.from,
    required this.to,
    required this.size,
    required this.duration,
    required this.onDone,
    required this.child,
  });

  final Offset from;
  final Offset to;
  final double size;
  final Duration duration;
  final VoidCallback onDone;
  final Widget child;

  @override
  State<_FlyingThumb> createState() => _FlyingThumbState();
}

class _FlyingThumbState extends State<_FlyingThumb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..forward().whenComplete(widget.onDone);

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  /// Quadratic bezier with the control point raised above both ends.
  Offset _point(double t) {
    final p0 = widget.from;
    final p2 = widget.to;
    final control = Offset(
      (p0.dx + p2.dx) / 2,
      (p0.dy < p2.dy ? p0.dy : p2.dy) - 120,
    );
    final u = 1 - t;
    return p0 * (u * u) + control * (2 * u * t) + p2 * (t * t);
  }

  @override
  Widget build(BuildContext context) {
    final curve = context.motion.base.curve;
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, child) {
          final t = curve.transform(_anim.value);
          final p = _point(t);
          final scale = 1 - 0.5 * t;
          return Positioned(
            left: p.dx - widget.size / 2,
            top: p.dy - widget.size / 2,
            child: Opacity(
              opacity: (1 - t * 0.3).clamp(0.0, 1.0),
              child: Transform.scale(scale: scale, child: child),
            ),
          );
        },
        child: ClipRRect(
          borderRadius: context.radius.rS,
          child: SizedBox.square(dimension: widget.size, child: widget.child),
        ),
      ),
    );
  }
}
