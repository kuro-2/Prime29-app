import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';
import 'package:prime29_ui/src/tokens/motion.dart';

/// Controller to trigger a [ShakeOnError] from outside (e.g. the item sheet
/// when a required modifier group is missing).
class ShakeController extends ChangeNotifier {
  void shake() => notifyListeners();
}

/// Shakes its child 3 × 4 px over 240 ms with a warning haptic
/// (DESIGN.md §8.4). Under reduce-motion only the haptic fires.
class ShakeOnError extends StatefulWidget {
  const new({required this.controller, required this.child, super.key});

  final ShakeController controller;
  final Widget child;

  @override
  State<ShakeOnError> createState() => _ShakeOnErrorState();
}

class _ShakeOnErrorState extends State<ShakeOnError>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(vsync: this);

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onShake);
  }

  @override
  void didUpdateWidget(ShakeOnError oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onShake);
      widget.controller.addListener(_onShake);
    }
  }

  void _onShake() {
    Prime29Haptics.warning();
    if (context.reduceMotion) return;
    _anim
      ..duration = context.motion.shake
      ..forward(from: 0);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onShake);
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final distance = context.motion.shakeDistance;
    return AnimatedBuilder(
      animation: _anim,
      builder: (context, child) {
        // Three full oscillations, damped to zero at the end.
        final t = _anim.value;
        final dx = math.sin(t * math.pi * 6) * distance * (1 - t);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}
