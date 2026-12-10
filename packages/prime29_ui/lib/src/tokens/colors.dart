import 'package:material_ui/material_ui.dart';

/// Colour tokens from DESIGN.md §1. Feature code reads these through
/// `context.tokens` and never hard-codes a colour.
@immutable
class Prime29Colors extends ThemeExtension<Prime29Colors> {
  const new({
    required this.paper,
    required this.surface,
    required this.surfaceSunken,
    required this.line,
    required this.lineStrong,
    required this.ink,
    required this.inkMuted,
    required this.inkSubtle,
    required this.tomato,
    required this.tomatoPressed,
    required this.tomatoTint,
    required this.onTomato,
    required this.basil,
    required this.basilTint,
    required this.saffron,
    required this.saffronTint,
    required this.chili,
    required this.chiliTint,
    required this.sky,
    required this.skyTint,
    required this.onInk,
    required this.scrim,
  });

  /// Light theme (DESIGN.md §1.1).
  static const light = Prime29Colors(
    paper: Color(0xFFFBF8F3),
    surface: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFF3EEE6),
    line: Color(0xFFE8E1D6),
    lineStrong: Color(0xFFD6CCBD),
    ink: Color(0xFF1E1B16),
    inkMuted: Color(0xFF5E574C),
    inkSubtle: Color(0xFF756D61),
    tomato: Color(0xFFD63D24),
    tomatoPressed: Color(0xFFAE2F1B),
    tomatoTint: Color(0xFFFCE9E4),
    onTomato: Color(0xFFFFFFFF),
    basil: Color(0xFF2F7D4F),
    basilTint: Color(0xFFE4F2E9),
    saffron: Color(0xFFE8A317),
    saffronTint: Color(0xFFFDF3DC),
    chili: Color(0xFFB42318),
    chiliTint: Color(0xFFFDECEA),
    sky: Color(0xFF2563A8),
    skyTint: Color(0xFFE7EFF8),
    onInk: Color(0xFFFFFFFF),
    scrim: Color(0x661E1B16), // ink at 40%
  );

  /// Dark theme (DESIGN.md §1.2). Tints = accent at 16% over `surface`.
  static final Prime29Colors dark = _darkFrom(
    paper: const Color(0xFF14120F),
    surface: const Color(0xFF1D1A16),
    surfaceSunken: const Color(0xFF26221D),
    line: const Color(0xFF332E27),
    lineStrong: const Color(0xFF463F35),
    ink: const Color(0xFFF5F0E8),
    inkMuted: const Color(0xFFBDB4A6),
    inkSubtle: const Color(0xFF9A9183),
    tomato: const Color(0xFFF26B52),
    basil: const Color(0xFF4CAF78),
    saffron: const Color(0xFFF2B636),
    chili: const Color(0xFFF0624F),
    sky: const Color(0xFF5B9BE0),
  );

  // A private builder keeps the `dark` tints derived from the accents.
  // ignore: prefer_constructors_over_static_methods
  static Prime29Colors _darkFrom({
    required Color paper,
    required Color surface,
    required Color surfaceSunken,
    required Color line,
    required Color lineStrong,
    required Color ink,
    required Color inkMuted,
    required Color inkSubtle,
    required Color tomato,
    required Color basil,
    required Color saffron,
    required Color chili,
    required Color sky,
  }) {
    Color tint(Color accent) =>
        Color.alphaBlend(accent.withValues(alpha: 0.16), surface);
    return Prime29Colors(
      paper: paper,
      surface: surface,
      surfaceSunken: surfaceSunken,
      line: line,
      lineStrong: lineStrong,
      ink: ink,
      inkMuted: inkMuted,
      inkSubtle: inkSubtle,
      tomato: tomato,
      tomatoPressed: Color.lerp(tomato, paper, 0.2)!,
      tomatoTint: tint(tomato),
      onTomato: paper,
      basil: basil,
      basilTint: tint(basil),
      saffron: saffron,
      saffronTint: tint(saffron),
      chili: chili,
      chiliTint: tint(chili),
      sky: sky,
      skyTint: tint(sky),
      onInk: paper,
      scrim: const Color(0x66000000),
    );
  }

  final Color paper;
  final Color surface;
  final Color surfaceSunken;
  final Color line;
  final Color lineStrong;
  final Color ink;
  final Color inkMuted;
  final Color inkSubtle;
  final Color tomato;
  final Color tomatoPressed;
  final Color tomatoTint;

  /// Label colour on a tomato fill (white in light, paper-dark in dark).
  final Color onTomato;
  final Color basil;
  final Color basilTint;
  final Color saffron;
  final Color saffronTint;
  final Color chili;
  final Color chiliTint;
  final Color sky;
  final Color skyTint;

  /// Text colour on an `ink` fill (snackbars, floating cart bar).
  final Color onInk;
  final Color scrim;

  @override
  Prime29Colors copyWith({
    Color? paper,
    Color? surface,
    Color? surfaceSunken,
    Color? line,
    Color? lineStrong,
    Color? ink,
    Color? inkMuted,
    Color? inkSubtle,
    Color? tomato,
    Color? tomatoPressed,
    Color? tomatoTint,
    Color? onTomato,
    Color? basil,
    Color? basilTint,
    Color? saffron,
    Color? saffronTint,
    Color? chili,
    Color? chiliTint,
    Color? sky,
    Color? skyTint,
    Color? onInk,
    Color? scrim,
  }) => Prime29Colors(
    paper: paper ?? this.paper,
    surface: surface ?? this.surface,
    surfaceSunken: surfaceSunken ?? this.surfaceSunken,
    line: line ?? this.line,
    lineStrong: lineStrong ?? this.lineStrong,
    ink: ink ?? this.ink,
    inkMuted: inkMuted ?? this.inkMuted,
    inkSubtle: inkSubtle ?? this.inkSubtle,
    tomato: tomato ?? this.tomato,
    tomatoPressed: tomatoPressed ?? this.tomatoPressed,
    tomatoTint: tomatoTint ?? this.tomatoTint,
    onTomato: onTomato ?? this.onTomato,
    basil: basil ?? this.basil,
    basilTint: basilTint ?? this.basilTint,
    saffron: saffron ?? this.saffron,
    saffronTint: saffronTint ?? this.saffronTint,
    chili: chili ?? this.chili,
    chiliTint: chiliTint ?? this.chiliTint,
    sky: sky ?? this.sky,
    skyTint: skyTint ?? this.skyTint,
    onInk: onInk ?? this.onInk,
    scrim: scrim ?? this.scrim,
  );

  @override
  Prime29Colors lerp(Prime29Colors? other, double t) {
    if (other == null) return this;
    Color l(Color a, Color b) => Color.lerp(a, b, t)!;
    return Prime29Colors(
      paper: l(paper, other.paper),
      surface: l(surface, other.surface),
      surfaceSunken: l(surfaceSunken, other.surfaceSunken),
      line: l(line, other.line),
      lineStrong: l(lineStrong, other.lineStrong),
      ink: l(ink, other.ink),
      inkMuted: l(inkMuted, other.inkMuted),
      inkSubtle: l(inkSubtle, other.inkSubtle),
      tomato: l(tomato, other.tomato),
      tomatoPressed: l(tomatoPressed, other.tomatoPressed),
      tomatoTint: l(tomatoTint, other.tomatoTint),
      onTomato: l(onTomato, other.onTomato),
      basil: l(basil, other.basil),
      basilTint: l(basilTint, other.basilTint),
      saffron: l(saffron, other.saffron),
      saffronTint: l(saffronTint, other.saffronTint),
      chili: l(chili, other.chili),
      chiliTint: l(chiliTint, other.chiliTint),
      sky: l(sky, other.sky),
      skyTint: l(skyTint, other.skyTint),
      onInk: l(onInk, other.onInk),
      scrim: l(scrim, other.scrim),
    );
  }
}
