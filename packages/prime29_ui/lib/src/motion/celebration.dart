import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';

/// Signature motion #8: a check mark that draws itself (500 ms stroke).
/// Under reduce-motion it appears fully drawn.
class CheckmarkDraw extends StatelessWidget {
  const new({this.size = 96, this.color, super.key});

  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final c = color ?? context.tokens.basil;
    if (context.reduceMotion) {
      return CustomPaint(
        size: Size.square(size),
        painter: _CheckPainter(progress: 1, color: c),
      );
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: context.motion.checkDraw,
      curve: context.motion.base.curve,
      builder: (context, t, _) => CustomPaint(
        size: Size.square(size),
        painter: _CheckPainter(progress: t, color: c),
      ),
    );
  }
}

class _CheckPainter extends CustomPainter {
  new({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.06;
    final circle = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final rect = Offset.zero & size;
    final ringProgress = (progress / 0.6).clamp(0.0, 1.0);
    canvas.drawArc(
      rect.deflate(stroke),
      -math.pi / 2,
      math.pi * 2 * ringProgress,
      false,
      circle,
    );
    final checkProgress = ((progress - 0.5) / 0.5).clamp(0.0, 1.0);
    if (checkProgress == 0) return;
    final path = Path()
      ..moveTo(size.width * 0.3, size.height * 0.52)
      ..lineTo(size.width * 0.45, size.height * 0.66)
      ..lineTo(size.width * 0.72, size.height * 0.38);
    final metric = path.computeMetrics().first;
    canvas.drawPath(
      metric.extractPath(0, metric.length * checkProgress),
      circle,
    );
  }

  @override
  bool shouldRepaint(_CheckPainter old) =>
      old.progress != progress || old.color != color;
}

/// Order-tracker current step: slow opacity breathing 1 ↔ 0.7 over 1.6 s.
/// The only idle animation allowed; disabled under reduce-motion.
class Breathing extends StatefulWidget {
  const new({required this.child, this.active = true, super.key});

  final Widget child;
  final bool active;

  @override
  State<Breathing> createState() => _BreathingState();
}

class _BreathingState extends State<Breathing>
    with SingleTickerProviderStateMixin {
  AnimationController? _anim;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(Breathing oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final run = widget.active && !context.reduceMotion;
    if (run && _anim == null) {
      _anim = AnimationController(vsync: this, duration: context.motion.breathe)
        ..repeat(reverse: true);
    } else if (!run && _anim != null) {
      _anim!.dispose();
      _anim = null;
    }
  }

  @override
  void dispose() {
    _anim?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final anim = _anim;
    if (anim == null) return widget.child;
    return FadeTransition(
      opacity: Tween<double>(begin: 1, end: 0.7).animate(anim),
      child: widget.child,
    );
  }
}

/// Signature motion #10: a short burst of 8 small saffron dots (600 ms) when
/// a reward unlocks. Wrap the element and set [trigger] to a new value to
/// fire. No-op under reduce-motion.
class DotBurst extends StatefulWidget {
  const new({required this.trigger, required this.child, super.key});

  /// Changing this value fires the burst.
  final Object? trigger;
  final Widget child;

  @override
  State<DotBurst> createState() => _DotBurstState();
}

class _DotBurstState extends State<DotBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this);

  @override
  void didUpdateWidget(DotBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger &&
        widget.trigger != null &&
        !context.reduceMotion) {
      _anim
        ..duration = context.motion.burst
        ..forward(from: 0);
    }
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = context.tokens.saffron;
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        widget.child,
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _anim,
            builder: (context, _) {
              final t = _anim.value;
              if (t == 0 || t == 1) return const SizedBox.shrink();
              return CustomPaint(
                size: const Size.square(1),
                painter: _BurstPainter(t: t, color: color),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BurstPainter extends CustomPainter {
  new({required this.t, required this.color});

  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final eased = Curves.easeOut.transform(t);
    final paint = Paint()..color = color.withValues(alpha: 1 - t);
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final r = 16 + 40 * eased;
      canvas.drawCircle(
        Offset(math.cos(angle) * r, math.sin(angle) * r),
        4 * (1 - t * 0.5),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_BurstPainter old) => old.t != t;
}
