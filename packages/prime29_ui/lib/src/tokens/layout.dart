import 'package:material_ui/material_ui.dart';

/// Spacing tokens (DESIGN.md §3): 4 px base, 8 px rhythm. Read via
/// `context.space`.
@immutable
class Prime29Space extends ThemeExtension<Prime29Space> {
  const new();

  static const standard = Prime29Space();

  double get s1 => 4;
  double get s2 => 8;
  double get s3 => 12;
  double get s4 => 16;
  double get s5 => 20;
  double get s6 => 24;
  double get s8 => 32;
  double get s10 => 40;
  double get s12 => 48;
  double get s16 => 64;

  /// Horizontal screen padding on phones / tablets.
  double get screenPhone => s5;
  double get screenTablet => s8;

  /// Gap between sections, between list cards, and inside cards.
  double get section => s6;
  double get cardGap => s3;
  double get cardInset => s4;

  /// Primary bottom action height and minimum touch target.
  double get buttonHeight => 54;
  double get touchTarget => 48;

  /// Merchant order actions are larger for kitchen use (DESIGN.md §9).
  double get merchantAction => 64;

  /// Input / segmented heights.
  double get inputHeight => 56;
  double get segmentedHeight => 44;

  /// Grid (merchant/tablet/web).
  double get gutter => s6;
  double get maxContentWidth => 1280;

  /// Breakpoints: compact < 600, medium 600–1023, expanded ≥ 1024.
  double get mediumBreakpoint => 600;
  double get expandedBreakpoint => 1024;

  /// Horizontal screen padding for the given width.
  double screenPadding(double width) =>
      width >= mediumBreakpoint ? screenTablet : screenPhone;

  @override
  Prime29Space copyWith() => this;

  @override
  Prime29Space lerp(Prime29Space? other, double t) => this;
}

/// Radius tokens (DESIGN.md §4). Read via `context.radius`.
@immutable
class Prime29Radius extends ThemeExtension<Prime29Radius> {
  const new();

  static const standard = Prime29Radius();

  // Design: chips 6, inputs & thumbnails 12, cards 16, sheets 24, pills.
  double get xs => 6;
  double get s => 12;
  double get m => 16;
  double get l => 24;
  double get full => 999;

  BorderRadius get rXs => BorderRadius.circular(xs);
  BorderRadius get rS => BorderRadius.circular(s);
  BorderRadius get rM => BorderRadius.circular(m);
  BorderRadius get rL => BorderRadius.circular(l);
  BorderRadius get rFull => BorderRadius.circular(full);

  /// Bottom sheets: rounded top corners only.
  BorderRadius get sheetTop => BorderRadius.vertical(top: Radius.circular(l));

  @override
  Prime29Radius copyWith() => this;

  @override
  Prime29Radius lerp(Prime29Radius? other, double t) => this;
}

/// Elevation tokens (DESIGN.md §4): only three levels. Read via
/// `context.elevation`.
@immutable
class Prime29Elevation extends ThemeExtension<Prime29Elevation> {
  const new({required this.shadowColor});

  static const light = Prime29Elevation(shadowColor: Color(0xFF000000));
  static const dark = Prime29Elevation(shadowColor: Color(0xFF000000));

  final Color shadowColor;

  /// e0: flat — use borders instead.
  List<BoxShadow> get e0 => const [];

  /// e1: floating bars / FAB.
  /// Dark room: cards are flat with a border; floating cards get depth.
  List<BoxShadow> get e1 => [
    BoxShadow(
      color: shadowColor.withValues(alpha: 0.45),
      offset: const Offset(0, 8),
      blurRadius: 20,
    ),
  ];

  /// e2: sheets and dialogs.
  List<BoxShadow> get e2 => [
    BoxShadow(
      color: shadowColor.withValues(alpha: 0.14),
      offset: const Offset(0, 12),
      blurRadius: 40,
    ),
  ];

  @override
  Prime29Elevation copyWith({Color? shadowColor}) =>
      Prime29Elevation(shadowColor: shadowColor ?? this.shadowColor);

  @override
  Prime29Elevation lerp(Prime29Elevation? other, double t) => other == null
      ? this
      : Prime29Elevation(
          shadowColor: Color.lerp(shadowColor, other.shadowColor, t)!,
        );
}
