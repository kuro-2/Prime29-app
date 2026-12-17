import 'package:material_ui/material_ui.dart';

/// Colour tokens (DESIGN.md §1, the Prime Concepts Detroit system: a dark,
/// quiet room with warm off-white type and one signal red). Feature code reads
/// these through `context.tokens` and never hard-codes a colour.
///
/// | design            | token                                   |
/// |-------------------|-----------------------------------------|
/// | ground #171717    | `paper`                                |
/// | card #222222      | `surface`                              |
/// | deep #0B0B0B      | `surfaceSunken` / `deep`               |
/// | rule #2E2E2E      | `line`; border #3A3A3A `lineStrong`    |
/// | ink #F3F3F2       | `ink`; muted #A3A3A0 `inkMuted`        |
/// | pill #F3F3F2      | `tomato` (primary fill) + `onTomato`   |
/// | red #F70206       | `accent` (dot, kickers, progress)      |
///
/// The app is dark only: `light` and `dark` are the same room.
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

  static const dark = Prime29Colors(
    paper: Color(0xFF171717),
    surface: Color(0xFF222222),
    surfaceSunken: Color(0xFF0B0B0B),
    line: Color(0xFF2E2E2E),
    lineStrong: Color(0xFF3A3A3A),
    ink: Color(0xFFF3F3F2),
    inkMuted: Color(0xFFA3A3A0),
    inkSubtle: Color(0xFF8A8A87),
    tomato: Color(0xFFF3F3F2),
    tomatoPressed: Color(0xFFFFFFFF),
    tomatoTint: Color(0xFF2A2A2A),
    onTomato: Color(0xFF171717),
    accent: Color(0xFFF70206),
    plum: Color(0xFF0B0B0B),
    onPlum: Color(0xFFF3F3F2),
    basil: Color(0xFF5FCE8E),
    basilTint: Color(0xFF1C2E23),
    onBasil: Color(0xFF0B1A11),
    saffron: Color(0xFFF2B636),
    saffronTint: Color(0xFF332A17),
    chili: Color(0xFFFF4D4A),
    chiliTint: Color(0xFF3A1717),
    sky: Color(0xFF7FB0E8),
    skyTint: Color(0xFF1B2633),
    onInk: Color(0xFF171717),
    scrim: Color(0x9E000000),
  );

  /// Same as [dark]: the design has one, dark, room.
  static const Prime29Colors light = dark;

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
  Color get deep => surfaceSunken;
  Color get blush => tomatoTint;
  Color get muted => inkMuted;

  /// Secondary copy that sits a step above muted (#C9C9C6).
  Color get soft => const Color(0xFFC9C9C6);
  Color get magenta => tomato;
  Color get onMagenta => onTomato;

  /// The signal red: the full stop after titles, kickers, progress.
  Color get red => accent;

  /// Bottom bar (#111111).
  Color get bar => const Color(0xFF111111);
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
