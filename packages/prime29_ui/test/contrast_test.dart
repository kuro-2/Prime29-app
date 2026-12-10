import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/prime29_ui.dart';

/// DESIGN.md §1: every text/background pair must pass WCAG AA (4.5:1).
void main() {
  void expectAA(String name, Color fg, Color bg) {
    final ratio = contrastRatio(fg, bg);
    expect(
      ratio,
      greaterThanOrEqualTo(4.5),
      reason: '$name is ${ratio.toStringAsFixed(2)}:1 (needs 4.5:1)',
    );
  }

  for (final (theme, c) in [
    ('light', Prime29Colors.light),
    ('dark', Prime29Colors.dark),
  ]) {
    group('$theme theme', () {
      test('text on backgrounds', () {
        for (final (bgName, bg) in [
          ('paper', c.paper),
          ('surface', c.surface),
        ]) {
          expectAA('ink on $bgName', c.ink, bg);
          expectAA('inkMuted on $bgName', c.inkMuted, bg);
          expectAA('inkSubtle on $bgName', c.inkSubtle, bg);
        }
        expectAA('ink on surfaceSunken', c.ink, c.surfaceSunken);
        expectAA('inkMuted on surfaceSunken', c.inkMuted, c.surfaceSunken);
      });

      test('primary CTA label', () {
        expectAA('onTomato on tomato', c.onTomato, c.tomato);
      });

      test('inverse surfaces', () {
        expectAA('onInk on ink', c.onInk, c.ink);
      });

      test('semantic text on tints', () {
        expectAA('ink on tomatoTint', c.ink, c.tomatoTint);
        expectAA('ink on saffronTint', c.ink, c.saffronTint);
        expectAA('ink on basilTint', c.ink, c.basilTint);
        expectAA('ink on chiliTint', c.ink, c.chiliTint);
        expectAA('ink on skyTint', c.ink, c.skyTint);
      });
    });
  }

  group('light accent text on paper', () {
    const c = Prime29Colors.light;
    test('basil, chili and sky are readable as text', () {
      expectAA('basil on paper', c.basil, c.paper);
      expectAA('chili on paper', c.chili, c.paper);
      expectAA('sky on paper', c.sky, c.paper);
      expectAA('chili on chiliTint', c.chili, c.chiliTint);
    });
  });

  test('ensureContrastWithWhite darkens failing brand colours', () {
    const yellow = Color(0xFFFFD400);
    final fixed = ensureContrastWithWhite(yellow);
    expect(contrastRatio(fixed, const Color(0xFFFFFFFF)), greaterThan(4.5));
  });
}
