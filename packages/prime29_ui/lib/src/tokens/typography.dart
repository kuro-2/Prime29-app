import 'package:material_ui/material_ui.dart';

/// Font families bundled in `prime29_ui` (DESIGN.md §2). Never fetched at
/// runtime.
abstract final class Prime29Fonts {
  static const package = 'prime29_ui';
  static const display = 'Baloo2';
  static const ui = 'NunitoSans';
  static const mono = 'GeistMono';
}

/// Text style tokens from DESIGN.md §2. Read via `context.text`.
@immutable
class Prime29Text extends ThemeExtension<Prime29Text> {
  const new({
    required this.displayL,
    required this.displayM,
    required this.displayS,
    required this.titleL,
    required this.titleM,
    required this.titleS,
    required this.bodyL,
    required this.bodyM,
    required this.bodyS,
    required this.label,
    required this.labelS,
    required this.price,
    required this.mono,
  });

  /// Builds every style in the given [color] (normally `ink`).
  factory withColor(Color color) {
    const tabular = [FontFeature.tabularFigures()];

    // Baloo 2: rounded display face for titles, headings and prices.
    TextStyle display(
      double size,
      double height, [
      FontWeight weight = FontWeight.w800,
      List<FontFeature>? features,
    ]) => TextStyle(
      fontFamily: Prime29Fonts.display,
      package: Prime29Fonts.package,
      fontSize: size,
      height: height / size,
      fontWeight: weight,
      color: color,
      fontFeatures: features,
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
    );

    TextStyle ui(
      double size,
      double height,
      FontWeight weight, {
      bool title = false,
      List<FontFeature>? features,
    }) => TextStyle(
      fontFamily: Prime29Fonts.ui,
      package: Prime29Fonts.package,
      fontSize: size,
      height: height / size,
      fontWeight: weight,
      letterSpacing: 0,
      color: color,
      fontFeatures: features,
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
    );

    return Prime29Text(
      // Design styles: title 26/30 800, heading 18/24 700 (Baloo 2);
      // body 15/21 600, caption 13/17 600 (Nunito Sans).
      displayL: display(36, 40),
      displayM: display(30, 34),
      displayS: display(26, 30),
      titleL: display(21, 26, FontWeight.w700),
      titleM: display(18, 24, FontWeight.w700),
      titleS: ui(15, 20, FontWeight.w800, title: true),
      bodyL: ui(17, 24, FontWeight.w600),
      bodyM: ui(15, 21, FontWeight.w600),
      bodyS: ui(13, 17, FontWeight.w600),
      label: ui(14, 20, FontWeight.w800),
      labelS: ui(12, 16, FontWeight.w700),
      price: display(18, 22, FontWeight.w800, tabular),
      mono: TextStyle(
        fontFamily: Prime29Fonts.mono,
        package: Prime29Fonts.package,
        fontSize: 15,
        height: 20 / 15,
        fontWeight: FontWeight.w500,
        color: color,
        fontFeatures: tabular,
        fontVariations: const [FontVariation('wght', 500)],
      ),
    );
  }

  final TextStyle displayL;
  final TextStyle displayM;
  final TextStyle displayS;
  final TextStyle titleL;
  final TextStyle titleM;
  final TextStyle titleS;
  final TextStyle bodyL;
  final TextStyle bodyM;
  final TextStyle bodyS;
  final TextStyle label;
  final TextStyle labelS;

  /// Prices and totals; always tabular figures.
  final TextStyle price;

  /// Order short codes ("#A7K2").
  final TextStyle mono;

  @override
  Prime29Text copyWith({
    TextStyle? displayL,
    TextStyle? displayM,
    TextStyle? displayS,
    TextStyle? titleL,
    TextStyle? titleM,
    TextStyle? titleS,
    TextStyle? bodyL,
    TextStyle? bodyM,
    TextStyle? bodyS,
    TextStyle? label,
    TextStyle? labelS,
    TextStyle? price,
    TextStyle? mono,
  }) => Prime29Text(
    displayL: displayL ?? this.displayL,
    displayM: displayM ?? this.displayM,
    displayS: displayS ?? this.displayS,
    titleL: titleL ?? this.titleL,
    titleM: titleM ?? this.titleM,
    titleS: titleS ?? this.titleS,
    bodyL: bodyL ?? this.bodyL,
    bodyM: bodyM ?? this.bodyM,
    bodyS: bodyS ?? this.bodyS,
    label: label ?? this.label,
    labelS: labelS ?? this.labelS,
    price: price ?? this.price,
    mono: mono ?? this.mono,
  );

  @override
  Prime29Text lerp(Prime29Text? other, double t) {
    if (other == null) return this;
    TextStyle l(TextStyle a, TextStyle b) => TextStyle.lerp(a, b, t)!;
    return Prime29Text(
      displayL: l(displayL, other.displayL),
      displayM: l(displayM, other.displayM),
      displayS: l(displayS, other.displayS),
      titleL: l(titleL, other.titleL),
      titleM: l(titleM, other.titleM),
      titleS: l(titleS, other.titleS),
      bodyL: l(bodyL, other.bodyL),
      bodyM: l(bodyM, other.bodyM),
      bodyS: l(bodyS, other.bodyS),
      label: l(label, other.label),
      labelS: l(labelS, other.labelS),
      price: l(price, other.price),
      mono: l(mono, other.mono),
    );
  }
}
