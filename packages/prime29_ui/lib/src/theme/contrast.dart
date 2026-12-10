import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// WCAG 2.x contrast ratio between two opaque colours (1.0 – 21.0).
double contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// Darkens [color] in HSL until white text on it passes WCAG AA (4.5:1).
/// Used for restaurant brand colours (DESIGN.md §1.3).
Color ensureContrastWithWhite(Color color, {double minRatio = 4.5}) {
  const white = Color(0xFFFFFFFF);
  var hsl = HSLColor.fromColor(color);
  while (contrastRatio(hsl.toColor(), white) < minRatio && hsl.lightness > 0) {
    hsl = hsl.withLightness(math.max(0, hsl.lightness - 0.02));
  }
  return hsl.toColor();
}
