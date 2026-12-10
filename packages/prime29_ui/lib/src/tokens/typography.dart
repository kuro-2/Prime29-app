
import 'package:material_ui/material_ui.dart';

/// Font families bundled in `prime29_ui` (DESIGN.md §2). Never fetched at
/// runtime.
abstract final class Prime29Fonts {
  static const package = 'prime29_ui';
  static const display = 'Fraunces';
  static const ui = 'Geist';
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

    TextStyle display(double size, double height) => TextStyle(
      fontFamily: Prime29Fonts.display,
      package: Prime29Fonts.package,
      fontSize: size,
      height: height / size,
      fontWeight: FontWeight.w600,
      letterSpacing: size * -0.005,
      color: color,
      fontVariations: [
        const FontVariation('wght', 600),
        const FontVariation('SOFT', 50),
        const FontVariation('WONK', 0),
        FontVariation('opsz', size.clamp(9, 144)),
      ],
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
      letterSpacing: title ? size * -0.002 : 0,
      color: color,
      fontFeatures: features,
      fontVariations: [FontVariation('wght', weight.value.toDouble())],
    );

    return Prime29Text(
      displayL: display(40, 44),
      displayM: display(30, 36),
      displayS: display(24, 30),
      titleL: ui(20, 26, FontWeight.w600, title: true),
      titleM: ui(17, 22, FontWeight.w600, title: true),
      titleS: ui(15, 20, FontWeight.w600, title: true),
      bodyL: ui(17, 24, FontWeight.w400),
      bodyM: ui(15, 22, FontWeight.w400),
      bodyS: ui(13, 18, FontWeight.w400),
      label: ui(15, 20, FontWeight.w600),
      labelS: ui(13, 16, FontWeight.w600),
      price: ui(17, 22, FontWeight.w600, features: tabular),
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
