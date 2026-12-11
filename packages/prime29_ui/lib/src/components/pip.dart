// SVG markup is split across adjacent string literals on purpose.
// ignore_for_file: missing_whitespace_between_adjacent_strings

import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';

/// Pip's moods (design system "Mascot"): one Pip per screen, customer side
/// only.
enum PipMood { happy, excited, cooking, sorry }

/// Pip, the talking takeout bag. Bobs gently, blinks, moves its mouth while
/// [talking], and jumps with confetti whenever [celebrate] changes.
/// All motion is off for reduced-motion users.
class PipMascot extends StatefulWidget {
  const new({
    this.mood = PipMood.happy,
    this.size = 62,
    this.talking = false,
    this.celebrate = 0,
    super.key,
  });

  final PipMood mood;
  final double size;
  final bool talking;

  /// Bump this number to make Pip jump and throw confetti.
  final int celebrate;

  @override
  State<PipMascot> createState() => _PipMascotState();
}

class _PipMascotState extends State<PipMascot> with TickerProviderStateMixin {
  late final AnimationController _bob = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  );
  late final AnimationController _yay = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  Timer? _blinkTimer;
  Timer? _talkTimer;
  bool _blink = false;
  bool _mouthOpen = true;
  bool _calm = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _calm = context.reduceMotion;
    if (_calm) {
      _bob.stop();
      _blinkTimer?.cancel();
    } else {
      if (!_bob.isAnimating) _bob.repeat(reverse: true);
      _blinkTimer ??= Timer.periodic(const Duration(seconds: 4), (_) {
        if (!mounted) return;
        setState(() => _blink = true);
        Timer(const Duration(milliseconds: 130), () {
          if (mounted) setState(() => _blink = false);
        });
      });
    }
    _syncTalking();
  }

  @override
  void didUpdateWidget(PipMascot old) {
    super.didUpdateWidget(old);
    if (widget.celebrate != old.celebrate && !_calm) {
      _yay.forward(from: 0);
    }
    if (widget.talking != old.talking) _syncTalking();
  }

  void _syncTalking() {
    _talkTimer?.cancel();
    _talkTimer = null;
    if (widget.talking && !_calm) {
      _talkTimer = Timer.periodic(const Duration(milliseconds: 240), (_) {
        if (mounted) setState(() => _mouthOpen = !_mouthOpen);
      });
    } else {
      _mouthOpen = true;
    }
  }

  @override
  void dispose() {
    _blinkTimer?.cancel();
    _talkTimer?.cancel();
    _bob.dispose();
    _yay.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final svg = pipSvg(
      mood: widget.mood,
      bag: c.magenta,
      face: c.onMagenta,
      ink: c.ink,
      blink: _blink,
      mouthOpen: _mouthOpen,
    );
    final art = SvgPicture.string(svg, width: widget.size, height: widget.size);
    return Semantics(
      image: true,
      label: 'Pip the takeout bag, ${widget.mood.name}',
      child: SizedBox.square(
        dimension: widget.size,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            AnimatedBuilder(
              animation: Listenable.merge([_bob, _yay]),
              builder: (context, child) {
                final bob = Curves.easeInOut.transform(_bob.value) * -4;
                final (dy, sx, sy, rot) = _yayPose(_yay.value);
                return Transform.translate(
                  offset: Offset(0, bob + dy),
                  child: Transform.rotate(
                    angle: rot,
                    child: Transform(
                      alignment: Alignment.bottomCenter,
                      transform: Matrix4.diagonal3Values(sx, sy, 1),
                      child: child,
                    ),
                  ),
                );
              },
              child: art,
            ),
            if (!_calm)
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedBuilder(
                    animation: _yay,
                    builder: (context, _) => _yay.isAnimating
                        ? CustomPaint(
                            painter: _Confetti(
                              t: _yay.value,
                              a: c.magenta,
                              b: c.plum,
                            ),
                          )
                        : const SizedBox.shrink(),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Keyframes from the design's `yay` animation (0.9 s).
  static (double, double, double, double) _yayPose(double t) {
    if (t <= 0 || t >= 1) return (0, 1, 1, 0);
    double lerp(double a, double b, double k) => a + (b - a) * k;
    const deg = math.pi / 180;
    if (t < .15) {
      final k = t / .15;
      return (0, lerp(1, 1.15, k), lerp(1, .85, k), 0);
    }
    if (t < .40) {
      final k = (t - .15) / .25;
      return (
        lerp(0, -14, k),
        lerp(1.15, .95, k),
        lerp(.85, 1.08, k),
        lerp(0, -8, k) * deg,
      );
    }
    if (t < .60) {
      final k = (t - .40) / .20;
      return (
        lerp(-14, -8, k),
        lerp(.95, 1, k),
        lerp(1.08, 1, k),
        lerp(-8, 8, k) * deg,
      );
    }
    if (t < .80) {
      final k = (t - .60) / .20;
      return (
        lerp(-8, 0, k),
        lerp(1, 1.08, k),
        lerp(1, .92, k),
        lerp(8, 0, k) * deg,
      );
    }
    final k = (t - .80) / .20;
    return (0, lerp(1.08, 1, k), lerp(.92, 1, k), 0);
  }
}

class _Confetti extends CustomPainter {
  const new({required this.t, required this.a, required this.b});

  final double t;
  final Color a;
  final Color b;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final k = Curves.easeOutCubic.transform(t.clamp(0, 1));
    for (var i = 0; i < 14; i++) {
      final angle = i / 14 * math.pi * 2;
      final r = (34 + (i % 3) * 12) * k * size.width / 62;
      final p = center + Offset(math.cos(angle) * r, math.sin(angle) * r);
      final side = 7 * (1 - .6 * k);
      canvas
        ..save()
        ..translate(p.dx, p.dy)
        ..rotate(i * 70 * math.pi / 180 * k)
        ..drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: side, height: side),
            const Radius.circular(2),
          ),
          Paint()..color = (i.isOdd ? a : b).withValues(alpha: 1 - k),
        )
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_Confetti old) => old.t != t;
}

String _hex(Color c) =>
    '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

/// Pip's artwork from the design system, as SVG markup.
String pipSvg({
  required PipMood mood,
  required Color bag,
  required Color face,
  required Color ink,
  bool blink = false,
  bool mouthOpen = true,
}) {
  final f = _hex(face);
  final i = _hex(ink);
  final m = _hex(bag);
  final s = 'fill="none" stroke-linecap="round" stroke-width="5" stroke="$f"';
  final eyes = mood == PipMood.excited
      ? '<path d="M38 66q7-10 14 0M68 66q7-10 14 0" $s/>'
      : blink
      ? '<path d="M39 63h12M69 63h12" $s/>'
      : '<circle cx="45" cy="63" r="6" fill="$f"/>'
            '<circle cx="75" cy="63" r="6" fill="$f"/>';
  final brow = mood == PipMood.sorry
      ? '<path d="M37 53l14-5M83 53l-14-5" $s/>'
      : '';
  final mouth = mood == PipMood.sorry
      ? '<path d="M50 88q10-8 20 0" $s/>'
      : mouthOpen
      ? '<path d="M47 77q13 20 26 0z" fill="$f"/>'
      : '<path d="M47 77q13 6 26 0z" fill="$f"/>';
  final steam = mood == PipMood.cooking
      ? '<path d="M20 28q-9-9 0-18M100 28q9-9 0-18" fill="none" stroke="$i" '
            'stroke-width="4" stroke-linecap="round"/>'
      : '';
  final arms = mood == PipMood.excited
      ? '<g fill="none" stroke-width="7" stroke-linecap="round" stroke="$m">'
            '<path d="M27 62Q8 54 7 34"/><path d="M93 62q19-8 20-28"/></g>'
      : '';
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 120 120">'
      '$steam'
      '<path d="M44 26C44 2 76 2 76 26" fill="none" stroke="$i" '
      'stroke-width="6"/>'
      '<path d="M24 24l9 7 9-7 9 7 9-7 9 7 9-7 9 7 9-7 5 82q0 8-8 8H27q-8 '
      '0-8-8z" fill="$m"/>'
      '$arms$eyes$brow$mouth</svg>';
}

/// The blush "stage" at the top of customer screens: Pip and a speech
/// bubble that types its line out. Pip says one thing at a time.
class PipStage extends StatefulWidget {
  const new({
    required this.message,
    this.mood = PipMood.happy,
    this.celebrate = 0,
    this.trailing,
    super.key,
  });

  /// Under 70 characters (brand voice).
  final String message;
  final PipMood mood;
  final int celebrate;

  /// Optional round button at the end (e.g. the voice toggle).
  final Widget? trailing;

  @override
  State<PipStage> createState() => _PipStageState();
}

class _PipStageState extends State<PipStage> {
  Timer? _typer;
  int _shown = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_typer == null && _shown == 0) _type();
  }

  @override
  void didUpdateWidget(PipStage old) {
    super.didUpdateWidget(old);
    if (old.message != widget.message) _type();
  }

  void _type() {
    _typer?.cancel();
    if (context.reduceMotion) {
      setState(() => _shown = widget.message.length);
      return;
    }
    setState(() => _shown = 0);
    _typer = Timer.periodic(const Duration(milliseconds: 28), (t) {
      if (!mounted) return t.cancel();
      setState(() => _shown++);
      if (_shown >= widget.message.length) t.cancel();
    });
  }

  @override
  void dispose() {
    _typer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    final typing = _shown < widget.message.length;
    return Container(
      padding: EdgeInsets.all(s.s2),
      decoration: BoxDecoration(
        color: c.blush,
        borderRadius: context.radius.rM,
      ),
      child: Row(
        children: [
          PipMascot(
            mood: widget.mood,
            talking: typing,
            celebrate: widget.celebrate,
          ),
          SizedBox(width: s.s2),
          Expanded(
            child: Semantics(
              liveRegion: true,
              label: widget.message,
              excludeSemantics: true,
              child: Container(
                constraints: const BoxConstraints(minHeight: 42),
                padding: EdgeInsets.symmetric(horizontal: s.s3, vertical: s.s2),
                decoration: BoxDecoration(
                  color: c.surface,
                  borderRadius: context.radius.rM,
                ),
                alignment: Alignment.centerLeft,
                child: Text(
                  widget.message.substring(
                    0,
                    _shown.clamp(0, widget.message.length),
                  ),
                  style: context.text.bodyM.copyWith(
                    fontSize: 14,
                    height: 19 / 14,
                  ),
                ),
              ),
            ),
          ),
          if (widget.trailing != null) ...[
            SizedBox(width: s.s2),
            widget.trailing!,
          ],
        ],
      ),
    );
  }
}
