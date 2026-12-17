import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:prime29_ui/src/tokens/colors.dart';
import 'package:prime29_ui/src/tokens/layout.dart';
import 'package:prime29_ui/src/tokens/motion.dart';
import 'package:prime29_ui/src/tokens/typography.dart';

/// Builds Material 3 [ThemeData] from Prime29 tokens so default Material
/// widgets already look on-brand (DESIGN.md §12).
abstract final class Prime29Theme {
  /// The design has one, dark, room: light mode renders it too.
  static ThemeData light() => _build(Brightness.dark, Prime29Colors.light);

  static ThemeData dark() => _build(Brightness.dark, Prime29Colors.dark);

  static ThemeData _build(Brightness brightness, Prime29Colors c) {
    final text = Prime29Text.withColor(c.ink);
    const space = Prime29Space.standard;
    const radius = Prime29Radius.standard;
    final elevation = brightness == Brightness.light
        ? Prime29Elevation.light
        : Prime29Elevation.dark;

    final scheme = ColorScheme(
      brightness: brightness,
      primary: c.tomato,
      onPrimary: c.onTomato,
      primaryContainer: c.tomatoTint,
      onPrimaryContainer: c.ink,
      secondary: c.plum,
      onSecondary: c.onPlum,
      tertiary: c.saffron,
      onTertiary: c.ink,
      error: c.chili,
      onError: c.onInk,
      errorContainer: c.chiliTint,
      onErrorContainer: c.chili,
      surface: c.surface,
      onSurface: c.ink,
      onSurfaceVariant: c.inkMuted,
      surfaceContainerLowest: c.surface,
      surfaceContainerLow: c.paper,
      surfaceContainer: c.surfaceSunken,
      surfaceContainerHigh: c.surfaceSunken,
      surfaceContainerHighest: c.surfaceSunken,
      outline: c.lineStrong,
      outlineVariant: c.line,
      scrim: c.scrim,
      shadow: elevation.shadowColor,
      inverseSurface: c.ink,
      onInverseSurface: c.onInk,
      inversePrimary: c.tomatoTint,
    );

    final textTheme = TextTheme(
      displayLarge: text.displayL,
      displayMedium: text.displayM,
      displaySmall: text.displayS,
      headlineLarge: text.displayM,
      headlineMedium: text.displayS,
      headlineSmall: text.titleL,
      titleLarge: text.titleL,
      titleMedium: text.titleM,
      titleSmall: text.titleS,
      bodyLarge: text.bodyL,
      bodyMedium: text.bodyM,
      bodySmall: text.bodyS.copyWith(color: c.inkMuted),
      labelLarge: text.label,
      labelMedium: text.labelS,
      labelSmall: text.labelS,
    );

    // Design: pill buttons.
    const buttonShape = StadiumBorder();
    final buttonSize = Size(space.touchTarget, space.buttonHeight);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.paper,
      canvasColor: c.paper,
      textTheme: textTheme,
      fontFamily: Prime29Fonts.ui,
      dividerColor: c.line,
      splashFactory: NoSplash.splashFactory,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        },
      ),
      extensions: [c, text, space, radius, elevation, Prime29Motion.standard],
      appBarTheme: AppBarTheme(
        backgroundColor: c.paper,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.titleL,
      ),
      dividerTheme: DividerThemeData(color: c.line, thickness: 1, space: 1),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: c.tomato,
          foregroundColor: c.onTomato,
          disabledBackgroundColor: c.surfaceSunken,
          disabledForegroundColor: c.inkSubtle,
          minimumSize: buttonSize,
          shape: buttonShape,
          textStyle: text.caps,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: c.ink,
          side: BorderSide(color: c.lineStrong),
          minimumSize: buttonSize,
          shape: buttonShape,
          textStyle: text.caps,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: c.ink,
          minimumSize: Size.square(space.touchTarget),
          textStyle: text.label,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface,
        contentPadding: EdgeInsets.symmetric(
          horizontal: space.s4,
          vertical: space.s4,
        ),
        labelStyle: text.bodyM.copyWith(color: c.inkMuted),
        hintStyle: text.bodyM.copyWith(color: c.inkSubtle),
        helperStyle: text.bodyS.copyWith(color: c.inkMuted),
        errorStyle: text.bodyS.copyWith(color: c.chili),
        border: OutlineInputBorder(
          borderRadius: radius.rS,
          borderSide: BorderSide(color: c.lineStrong),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radius.rS,
          borderSide: BorderSide(color: c.lineStrong),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radius.rS,
          borderSide: BorderSide(color: c.ink, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radius.rS,
          borderSide: BorderSide(color: c.chili),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radius.rS,
          borderSide: BorderSide(color: c.chili, width: 2),
        ),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: radius.rM,
          side: BorderSide(color: c.lineStrong),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.paper,
        surfaceTintColor: Colors.transparent,
        modalBarrierColor: c.scrim,
        shape: RoundedRectangleBorder(borderRadius: radius.sheetTop),
        showDragHandle: true,
        dragHandleColor: c.lineStrong,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: radius.rL),
        titleTextStyle: text.titleL,
        contentTextStyle: text.bodyM,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: c.ink,
        contentTextStyle: text.bodyM.copyWith(color: c.onInk),
        actionTextColor: c.onInk,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: radius.rM),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: Colors.transparent,
        selectedColor: c.tomato,
        secondarySelectedColor: c.tomato,
        labelStyle: text.label.copyWith(fontWeight: FontWeight.w500),
        secondaryLabelStyle: text.label.copyWith(
          fontWeight: FontWeight.w500,
          color: c.onTomato,
        ),
        checkmarkColor: c.onTomato,
        side: BorderSide(color: c.lineStrong),
        shape: const StadiumBorder(),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.accent,
        linearTrackColor: c.lineStrong,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.bar,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        elevation: 0,
        height: 64,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelS.copyWith(
            fontSize: 11,
            color: s.contains(WidgetState.selected) ? c.ink : c.inkMuted,
            fontWeight: s.contains(WidgetState.selected)
                ? FontWeight.w600
                : FontWeight.w400,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? c.ink : c.inkMuted,
          ),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.onTomato : c.inkMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.tomato : c.lineStrong,
        ),
        trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
      ),
    );
  }
}

/// Token accessors: `context.tokens.tomato`, `context.space.s4`,
/// `context.motion.base`, `context.text.titleM`.
extension Prime29ThemeX on BuildContext {
  Prime29Colors get tokens =>
      Theme.of(this).extension<Prime29Colors>() ?? Prime29Colors.light;

  Prime29Text get text =>
      Theme.of(this).extension<Prime29Text>() ??
      Prime29Text.withColor(tokens.ink);

  Prime29Space get space =>
      Theme.of(this).extension<Prime29Space>() ?? Prime29Space.standard;

  Prime29Radius get radius =>
      Theme.of(this).extension<Prime29Radius>() ?? Prime29Radius.standard;

  Prime29Elevation get elevation =>
      Theme.of(this).extension<Prime29Elevation>() ?? Prime29Elevation.light;

  Prime29Motion get motion =>
      Theme.of(this).extension<Prime29Motion>() ?? Prime29Motion.standard;

  /// True when the platform or user asked for reduced motion.
  bool get reduceMotion => reduceMotionOf(this);
}
