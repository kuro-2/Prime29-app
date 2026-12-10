import 'dart:async';

import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart';

/// Duration + curve pair.
@immutable
class MotionSpec {
  const new(this.duration, this.curve);

  final Duration duration;
  final Curve curve;
}

/// Motion tokens (DESIGN.md §6.1). Read via `context.motion`.
///
/// Rule: enter slower, exit faster; nothing longer than 400 ms except the
/// order-confirmed moment.
@immutable
class Prime29Motion extends ThemeExtension<Prime29Motion> {
  const new();

  static const standard = Prime29Motion();

  static const _emphasized = Cubic(0.2, 0, 0, 1);

  MotionSpec get instant =>
      const MotionSpec(Duration(milliseconds: 90), Curves.easeOut);
  MotionSpec get quick =>
      const MotionSpec(Duration(milliseconds: 160), _emphasized);
  MotionSpec get base =>
      const MotionSpec(Duration(milliseconds: 240), _emphasized);
  MotionSpec get gentle =>
      const MotionSpec(Duration(milliseconds: 360), _emphasized);
  MotionSpec get exit =>
      const MotionSpec(Duration(milliseconds: 200), Cubic(0.3, 0, 1, 1));

  /// Sheets drag/release, cart badge bump.
  SpringDescription get spring =>
      const SpringDescription(mass: 1, stiffness: 420, damping: 34);

  /// Fly-to-cart arc (§6.2 #3).
  Duration get flyToCart => const Duration(milliseconds: 450);

  /// Stagger between items in a fade-up sequence (§6.2 #2).
  Duration get stagger => const Duration(milliseconds: 30);

  /// Check-mark stroke on order confirmation (§6.2 #8).
  Duration get checkDraw => const Duration(milliseconds: 500);

  /// Points/reward unlock burst (§6.2 #10).
  Duration get burst => const Duration(milliseconds: 600);

  /// Tracker current-step breathing (the only idle animation).
  Duration get breathe => const Duration(milliseconds: 1600);

  /// Image fade-in once loaded (§5).
  Duration get imageFade => const Duration(milliseconds: 200);

  /// Error shake: 3 × 4 px over 240 ms (§8.4).
  Duration get shake => const Duration(milliseconds: 240);
  double get shakeDistance => 4;

  /// Press feedback scale (§6.2 #1).
  double get pressScale => 0.97;

  /// Order confirmation moment upper bound.
  Duration get confirmationMax => const Duration(milliseconds: 1200);

  @override
  Prime29Motion copyWith() => this;

  @override
  Prime29Motion lerp(Prime29Motion? other, double t) => this;
}

/// Whether motion should be reduced (platform setting or test override).
bool reduceMotionOf(BuildContext context) =>
    MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Haptic tokens (DESIGN.md §6.3). The platform already respects the user's
/// system haptics setting.
abstract final class Prime29Haptics {
  /// Chip / segment change.
  static void selection() => unawaited(HapticFeedback.selectionClick());

  /// Add / increase quantity.
  static void light() => unawaited(HapticFeedback.lightImpact());

  /// Add to cart, place order.
  static void medium() => unawaited(HapticFeedback.mediumImpact());

  /// Order confirmed, reward unlocked.
  static void success() => unawaited(HapticFeedback.heavyImpact());

  /// Validation error.
  static void warning() => unawaited(HapticFeedback.vibrate());
}
