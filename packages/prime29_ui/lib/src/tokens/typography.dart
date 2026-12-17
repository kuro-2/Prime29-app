import 'package:material_ui/material_ui.dart';

/// Font families bundled in `prime29_ui` (DESIGN.md §2). Never fetched at
/// runtime.
abstract final class Prime29Fonts {
  static const package = 'prime29_ui';

  /// Poppins (OFL), the design's only face, at 300–700.
  static const display = 'Poppins';
  static const ui = 'Poppins';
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

    TextStyle poppins(
      double size,
      double height,
      FontWeight weight, {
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
    );

    return Prime29Text(
      // Design: reel name 30/700, page title 24/700 ("Order."), section
      // title 20–22/700, card title 15–17/600, body 14/400, caption 12/400,
      // kicker 11/600 caps, button 13/700 caps.
      displayL: poppins(34, 38, FontWeight.w700, features: tabular),
      displayM: poppins(30, 34, FontWeight.w700),
      displayS: poppins(24, 30, FontWeight.w700),
      titleL: poppins(20, 26, FontWeight.w700),
      titleM: poppins(17, 23, FontWeight.w600),
      titleS: poppins(15, 21, FontWeight.w600),
      bodyL: poppins(15, 22, FontWeight.w400),
      bodyM: poppins(14, 21, FontWeight.w400),
      bodyS: poppins(12, 17, FontWeight.w400),
      label: poppins(13, 18, FontWeight.w600),
      labelS: poppins(11, 15, FontWeight.w600),
      price: poppins(15, 21, FontWeight.w600, features: tabular),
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

  /// Spaced small caps over sections ("POPULAR ITEMS"). Uppercase the
  /// string yourself, or use the `Kicker` widget.
  TextStyle get kicker => labelS.copyWith(letterSpacing: 3);

  /// Button and pill labels ("RESERVE").
  TextStyle get caps =>
      label.copyWith(fontWeight: FontWeight.w700, letterSpacing: 1.2);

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
