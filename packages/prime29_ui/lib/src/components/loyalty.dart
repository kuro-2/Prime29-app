import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/components/feedback.dart';
import 'package:prime29_ui/src/components/food_image.dart';
import 'package:prime29_ui/src/icons/prime29_icons.dart';
import 'package:prime29_ui/src/motion/rolling_number.dart';
import 'package:prime29_ui/src/theme/prime29_theme.dart';
import 'package:prime29_ui/src/tokens/typography.dart';

/// Brand-colour loyalty card: points in Baloo 2, tier, progress ring to the
/// next reward. Brand colour is darkened until white text passes AA.
class LoyaltyCard extends StatelessWidget {
  const new({
    required this.restaurantName,
    required this.points,
    required this.tierName,
    required this.nextRewardLabel,
    required this.progress,
    this.brandColor,
    this.logoUrl,
    this.onTap,
    super.key,
  });

  final String restaurantName;
  final int points;
  final String tierName;

  /// "360 pts to a free pizza"
  final String nextRewardLabel;

  /// 0–1 progress to the next reward.
  final double progress;
  final Color? brandColor;
  final String? logoUrl;
  final VoidCallback? onTap;

  static String formatPoints(int p) {
    final s = p.abs().toString();
    final b = StringBuffer(p < 0 ? '-' : '');
    for (var i = 0; i < s.length; i++) {
      if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
      b.write(s[i]);
    }
    return b.toString();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    // The design's plum rewards box; [brandColor] is kept for callers but
    // the Pip system always uses plum so white text stays readable.
    final bg = c.plum;
    final onBg = c.onPlum;
    return Semantics(
      button: onTap != null,
      label:
          '$restaurantName rewards, ${formatPoints(points)} points, '
          '$tierName tier, $nextRewardLabel',
      excludeSemantics: true,
      child: Material(
        color: bg,
        borderRadius: context.radius.rM,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: EdgeInsets.all(s.s5),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          LogoAvatar(
                            url: logoUrl,
                            name: restaurantName,
                            size: 32,
                            ringColor: onBg.withValues(alpha: 0.4),
                          ),
                          SizedBox(width: s.s2),
                          Expanded(
                            child: Text(
                              restaurantName,
                              style: context.text.titleS.copyWith(color: onBg),
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: s.s4),
                      RollingNumber(
                        value: points,
                        format: formatPoints,
                        style: context.text.displayL.copyWith(
                          color: onBg,
                          fontSize: 40,
                          height: 1.05,
                        ),
                      ),
                      Text(
                        'points',
                        style: context.text.bodyS.copyWith(color: onBg),
                      ),
                      SizedBox(height: s.s3),
                      Row(
                        children: [
                          Icon(Prime29Icons.crown, size: 16, color: c.saffron),
                          SizedBox(width: s.s1),
                          Text(
                            tierName,
                            style: context.text.labelS.copyWith(color: onBg),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(width: s.s4),
                ProgressRing(
                  progress: progress,
                  color: c.magenta,
                  track: onBg.withValues(alpha: 0.22),
                  size: 88,
                  child: Padding(
                    padding: EdgeInsets.all(s.s3),
                    child: Text(
                      nextRewardLabel,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: context.text.bodyS.copyWith(
                        color: onBg,
                        fontSize: 11,
                      ),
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

/// Saffron progress ring that animates to its value.
class ProgressRing extends StatelessWidget {
  const new({
    required this.progress,
    this.size = 64,
    this.color,
    this.track,
    this.child,
    super.key,
  });

  final double progress;
  final double size;
  final Color? color;
  final Color? track;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: progress.clamp(0, 1)),
        duration: context.reduceMotion
            ? Duration.zero
            : context.motion.gentle.duration,
        curve: context.motion.gentle.curve,
        builder: (context, v, child) => CustomPaint(
          painter: _RingPainter(
            progress: v,
            color: color ?? c.accent,
            track: track ?? c.line,
          ),
          child: Center(child: child),
        ),
        child: child,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  new({required this.progress, required this.color, required this.track});

  final double progress;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 6.0;
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final base = Paint()
      ..color = track
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas
      ..drawArc(rect, 0, math.pi * 2, false, base)
      ..drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * progress,
        false,
        base
          ..color = color
          ..strokeCap = StrokeCap.round,
      );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.track != track;
}

/// Reward catalog tile. Locked rewards stay in full colour with a subtle lock
/// tag showing points needed (no greyed-out photos).
class RewardTile extends StatelessWidget {
  const new({
    required this.name,
    required this.pointsCost,
    required this.onTap,
    this.imageUrl,
    this.pointsNeeded,
    super.key,
  });

  final String name;
  final int pointsCost;
  final String? imageUrl;

  /// Non-null when locked: points still needed.
  final int? pointsNeeded;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    final s = context.space;
    final locked = pointsNeeded != null && pointsNeeded! > 0;
    return Semantics(
      button: !locked,
      label:
          '$name, ${LoyaltyCard.formatPoints(pointsCost)} points'
          '${locked ? ', ${LoyaltyCard.formatPoints(pointsNeeded!)} '
                    'more points needed' : ''}',
      excludeSemantics: true,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: locked ? null : onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  FoodImage(
                    url: imageUrl,
                    fallbackLabel: name,
                    borderRadius: BorderRadius.zero,
                  ),
                  if (locked)
                    Positioned(
                      left: s.s2,
                      top: s.s2,
                      child: Prime29Tag(
                        label:
                            '${LoyaltyCard.formatPoints(pointsNeeded!)} '
                            'pts to go',
                        icon: Prime29Icons.lock,
                      ),
                    ),
                ],
              ),
              Padding(
                padding: EdgeInsets.all(s.s3),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: context.text.titleS, maxLines: 2),
                    SizedBox(height: s.s1),
                    Row(
                      children: [
                        Icon(Prime29Icons.coins, size: 14, color: c.saffron),
                        SizedBox(width: s.s1),
                        Flexible(
                          child: Text(
                            '${LoyaltyCard.formatPoints(pointsCost)} pts',
                            style: context.text.labelS.copyWith(
                              fontFeatures: context.text.price.fontFeatures,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Saffron rewards strip on the restaurant page:
/// "You have 640 pts · 360 to a free pizza".
class RewardsStrip extends StatelessWidget {
  const new({required this.message, this.onTap, super.key});

  final String message;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.tokens;
    return Material(
      color: c.blush,
      borderRadius: context.radius.rM,
      child: InkWell(
        borderRadius: context.radius.rM,
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(context.space.s3),
          child: Row(
            children: [
              Icon(Prime29Icons.coins, color: c.accent, size: 20),
              SizedBox(width: context.space.s2),
              Expanded(child: Text(message, style: context.text.bodyM)),
              if (onTap != null)
                Icon(Prime29Icons.chevronRight, color: c.inkMuted, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

/// Font family name re-exported for screens that render big numbers.
const String kDisplayFont = Prime29Fonts.display;

/// Points burst-friendly headline: "Nice — you earned 184 points."
class PointsEarnedBanner extends StatelessWidget {
  const new({required this.points, super.key});

  final int points;

  @override
  Widget build(BuildContext context) => InfoBanner(
    tone: Tone.rewards,
    message: 'Nice — you earned ${LoyaltyCard.formatPoints(points)} points.',
  );
}
