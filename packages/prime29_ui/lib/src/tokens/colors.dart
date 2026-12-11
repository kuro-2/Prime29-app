import 'package:material_ui/material_ui.dart';

/// Colour tokens (DESIGN.md §1, the "Pip" QSR system: mostly white, generous
/// space, soft shadows, one strong colour). Feature code reads these through
/// `context.tokens` and never hard-codes a colour.
///
/// Design-system names map onto the long-standing token names so every
/// screen picks the new look up automatically:
///
/// | design      | token                         |
/// |-------------|-------------------------------|
/// | ground      | `paper`                       |
/// | surface     | `surface`                     |
/// | blush       | `blush` (= `surfaceSunken`, `tomatoTint`) |
/// | ink / muted | `ink` / `inkMuted`            |
/// | line        | `line`                        |
/// | magenta     | `magenta` (= `tomato`)        |
/// | accent      | `accent` (magenta text/icons) |
/// | plum        | `plum` + `onPlum`             |
/// | success     | `basil` (= `success`)         |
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
    required this.accent,
    required this.plum,
    required this.onPlum,
    required this.basil,
    required this.basilTint,
    required this.onBasil,
    required this.saffron,
    required this.saffronTint,
    required this.chili,
    required this.chiliTint,
    required this.sky,
    required this.skyTint,
    required this.onInk,
    required this.scrim,
  });

  /// Light theme: the design's default.
  static const light = Prime29Colors(
    paper: Color(0xFFFFFFFF),
    surface: Color(0xFFFFFFFF),
    surfaceSunken: Color(0xFFFDF0F7),
    line: Color(0xFFF1DBE8),
    lineStrong: Color(0xFFE2C2D5),
    ink: Color(0xFF240A1D),
    inkMuted: Color(0xFF6D5566),
    inkSubtle: Color(0xFF75606F),
    tomato: Color(0xFFC2107A),
    tomatoPressed: Color(0xFF9C0C62),
    tomatoTint: Color(0xFFFDF0F7),
    onTomato: Color(0xFFFFFFFF),
    accent: Color(0xFFC2107A),
    plum: Color(0xFF3B0A2C),
    onPlum: Color(0xFFFFFFFF),
    basil: Color(0xFF146C3C),
    basilTint: Color(0xFFE4F3EA),
    onBasil: Color(0xFFFFFFFF),
    saffron: Color(0xFFB7791F),
    saffronTint: Color(0xFFFDF3DC),
    chili: Color(0xFFB42318),
    chiliTint: Color(0xFFFDECEA),
    sky: Color(0xFF2563A8),
    skyTint: Color(0xFFE7EFF8),
    onInk: Color(0xFFFFFFFF),
    scrim: Color(0xAA1A0614),
  );

  /// Dark theme from the design's dark column.
  static const dark = Prime29Colors(
    paper: Color(0xFF160A13),
    surface: Color(0xFF24121F),
    surfaceSunken: Color(0xFF33172B),
    line: Color(0xFF432539),
    lineStrong: Color(0xFF5A3550),
    ink: Color(0xFFFDEEF7),
    inkMuted: Color(0xFFC7AABD),
    inkSubtle: Color(0xFFB396A9),
    tomato: Color(0xFFC2107A),
    tomatoPressed: Color(0xFFD9338F),
    tomatoTint: Color(0xFF33172B),
    onTomato: Color(0xFFFFFFFF),
    accent: Color(0xFFFF7CC4),
    plum: Color(0xFF4A1239),
    onPlum: Color(0xFFFFFFFF),
    basil: Color(0xFF5FCE8E),
    basilTint: Color(0xFF1F3A2A),
    onBasil: Color(0xFF0F2417),
    saffron: Color(0xFFF2B636),
    saffronTint: Color(0xFF3D3019),
    chili: Color(0xFFF0624F),
    chiliTint: Color(0xFF3F1D1A),
    sky: Color(0xFF5B9BE0),
    skyTint: Color(0xFF1C2B3D),
    onInk: Color(0xFF160A13),
    scrim: Color(0xAA000000),
  );

  /// Page background (design: `ground`).
  final Color paper;

  /// Cards, sheets, tab bar.
  final Color surface;

  /// Quiet fills: food image wells, mascot stage, chips (design: `blush`).
  final Color surfaceSunken;

  /// Hairlines and card borders.
  final Color line;
  final Color lineStrong;
  final Color ink;

  /// Secondary text (design: `muted`).
  final Color inkMuted;
  final Color inkSubtle;

  /// Brand fill for primary actions (design: `magenta`).
  final Color tomato;
  final Color tomatoPressed;

  /// Selected / tinted backgrounds (design: `blush`).
  final Color tomatoTint;

  /// Text and Pip's face on magenta.
  final Color onTomato;

  /// Magenta for text and icons on ground, surface and blush.
  final Color accent;

  /// Premium panels: offers and the bag bar.
  final Color plum;
  final Color onPlum;

  /// Ready, unlocked and success states (design: `success`).
  final Color basil;
  final Color basilTint;
  final Color onBasil;
  final Color saffron;
  final Color saffronTint;
  final Color chili;
  final Color chiliTint;
  final Color sky;
  final Color skyTint;

  /// Text colour on an `ink` fill (snackbars).
  final Color onInk;
  final Color scrim;

  // Design-system names.
  Color get ground => paper;
  Color get blush => surfaceSunken;
  Color get muted => inkMuted;
  Color get magenta => tomato;
  Color get onMagenta => onTomato;
  Color get success => basil;
  Color get onSuccess => onBasil;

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
    Color? accent,
    Color? plum,
    Color? onPlum,
    Color? basil,
    Color? basilTint,
    Color? onBasil,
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
    accent: accent ?? this.accent,
    plum: plum ?? this.plum,
    onPlum: onPlum ?? this.onPlum,
    basil: basil ?? this.basil,
    basilTint: basilTint ?? this.basilTint,
    onBasil: onBasil ?? this.onBasil,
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
      accent: l(accent, other.accent),
      plum: l(plum, other.plum),
      onPlum: l(onPlum, other.onPlum),
      basil: l(basil, other.basil),
      basilTint: l(basilTint, other.basilTint),
      onBasil: l(onBasil, other.onBasil),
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
