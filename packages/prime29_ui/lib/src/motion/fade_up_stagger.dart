import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';

/// Content fades up 8 px, each child staggered by 30 ms (DESIGN.md §6.2 #2).
/// Under reduce-motion children fade in together with no movement.
class FadeUpStagger extends StatefulWidget {
  const new({
    required this.children,
    this.crossAxisAlignment = CrossAxisAlignment.start,
    super.key,
  });

  final List<Widget> children;
  final CrossAxisAlignment crossAxisAlignment;

  @override
  State<FadeUpStagger> createState() => _FadeUpStaggerState();
}

class _FadeUpStaggerState extends State<FadeUpStagger>
    with SingleTickerProviderStateMixin {
  AnimationController? _anim;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_anim != null) return;
    final motion = context.motion;
    final total =
        motion.base.duration + motion.stagger * (widget.children.length - 1);
    _anim = AnimationController(vsync: this, duration: total)..forward();
  }

  @override
  void dispose() {
    _anim?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final motion = context.motion;
    final anim = _anim!;
    final reduce = context.reduceMotion;
    final totalMs = anim.duration!.inMilliseconds.clamp(1, 1 << 30);
    return Column(
      crossAxisAlignment: widget.crossAxisAlignment,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < widget.children.length; i++)
          Builder(
            builder: (context) {
              final start = reduce
                  ? 0.0
                  : (motion.stagger.inMilliseconds * i) / totalMs;
              final end = reduce
                  ? 1.0
                  : (start + motion.base.duration.inMilliseconds / totalMs)
                        .clamp(0.0, 1.0);
              final curved = CurvedAnimation(
                parent: anim,
                curve: Interval(start, end, curve: motion.base.curve),
              );
              return FadeTransition(
                opacity: curved,
                child: reduce
                    ? widget.children[i]
                    : SlideTransition(
                        position: Tween(
                          begin: const Offset(0, 0.08),
                          end: Offset.zero,
                        ).animate(curved),
                        child: widget.children[i],
                      ),
              );
            },
          ),
      ],
    );
  }
}
