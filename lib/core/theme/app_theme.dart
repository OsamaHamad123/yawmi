import 'package:flutter/material.dart';

import '../design_system/tokens/tokens.dart';

/// Light + dark Material 3 themes assembled from the design tokens
/// (`lib/core/design_system/tokens/`). Component themes are set here so plain
/// Material widgets already look "Daab" before screens migrate to the
/// design-system components.
abstract final class AppTheme {
  /// Card radius. Prefer `context.ds.radii`.
  static const radius = 20.0;

  /// Minimum touch target. Prefer `context.ds.space.minTouch`.
  static const minTouch = 48.0;

  /// Fonts are bundled assets, so there is nothing to load or fetch.
  ///
  /// [googleFonts] is ignored. It only keeps the many existing
  /// `AppTheme.light(googleFonts: false)` call sites in tests compiling while
  /// other workstreams are in flight; drop it in one sweep afterwards.
  static ThemeData light({bool googleFonts = true}) => _build(
    colors: YawmiColors.light,
    elevation: YawmiElevation.light,
    brightness: Brightness.light,
  );

  /// Dark theme. [googleFonts] is ignored, see [light].
  static ThemeData dark({bool googleFonts = true}) => _build(
    colors: YawmiColors.dark,
    elevation: YawmiElevation.dark,
    brightness: Brightness.dark,
  );

  static ColorScheme _scheme(YawmiColors c, Brightness b) {
    final dark = b == Brightness.dark;
    return ColorScheme(
      brightness: b,
      primary: c.primary,
      onPrimary: c.onPrimary,
      primaryContainer: c.primarySoft,
      onPrimaryContainer: dark ? c.ink : c.primaryDeep,
      // The accent is the secondary color, but containers stay indigo-soft:
      // Material paints chips/nav indicators with secondaryContainer, and
      // amber must stay rare ("now / today" only).
      secondary: c.accent,
      onSecondary: c.onAccent,
      secondaryContainer: c.primarySoft,
      onSecondaryContainer: dark ? c.ink : c.primaryDeep,
      tertiary: c.success,
      onTertiary: dark ? c.onPrimary : Palette.white,
      error: c.error,
      onError: c.onError,
      errorContainer: c.error.withValues(alpha: 0.12),
      onErrorContainer: c.error,
      surface: c.surface,
      onSurface: c.ink,
      onSurfaceVariant: c.inkMuted,
      surfaceDim: c.bg,
      surfaceBright: c.surface,
      surfaceContainerLowest: dark ? c.bg : c.surface,
      surfaceContainerLow: dark ? c.surface : c.bg,
      surfaceContainer: dark ? c.surface : c.bg,
      surfaceContainerHigh: c.surface2,
      surfaceContainerHighest: c.surface2,
      outline: c.outline,
      outlineVariant: c.line,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: c.ink,
      onInverseSurface: c.bg,
      inversePrimary: dark ? Palette.indigo : Palette.indigoLight,
      surfaceTint: Colors.transparent,
    );
  }

  static TextTheme _textTheme(YawmiType t, YawmiColors c) {
    TextStyle d(double size, FontWeight w, double h) => YawmiFonts.displayStyle(
      TextStyle(fontSize: size, fontWeight: w, height: h, color: c.ink),
    );
    TextStyle u(double size, FontWeight w, double h) => YawmiFonts.uiStyle(
      TextStyle(fontSize: size, fontWeight: w, height: h, color: c.ink),
    );
    return TextTheme(
      displayLarge: t.numeralXl,
      displayMedium: t.display,
      displaySmall: d(26, FontWeight.w700, 1.3),
      headlineLarge: d(24, FontWeight.w700, 1.35),
      headlineMedium: t.headline,
      headlineSmall: d(20, FontWeight.w600, 1.35),
      titleLarge: t.title,
      titleMedium: u(16, FontWeight.w600, 1.45),
      titleSmall: u(14, FontWeight.w600, 1.45),
      bodyLarge: t.bodyL,
      bodyMedium: t.body,
      bodySmall: t.caption.copyWith(fontWeight: FontWeight.w400),
      labelLarge: u(14, FontWeight.w600, 1.4),
      labelMedium: t.label,
      labelSmall: t.caption,
    );
  }

  static ThemeData _build({
    required YawmiColors colors,
    required YawmiElevation elevation,
    required Brightness brightness,
  }) {
    const space = YawmiSpacing.standard;
    const radii = YawmiRadii.standard;
    const motion = YawmiMotion.standard;
    final c = colors;
    final type = YawmiType.build(ink: c.ink);
    final scheme = _scheme(c, brightness);
    final text = _textTheme(type, c);
    final minSize = Size(space.minTouch, space.minTouch);
    final buttonShape = RoundedRectangleBorder(
      borderRadius: radii.buttonBorder,
    );
    final buttonText = text.labelLarge;
    final buttonPadding = EdgeInsetsDirectional.symmetric(
      horizontal: space.x5,
      vertical: space.x3,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: c.bg,
      canvasColor: c.bg,
      textTheme: text,
      extensions: [c, space, radii, type, elevation, motion],
      appBarTheme: AppBarTheme(
        backgroundColor: c.bg,
        foregroundColor: c.ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.headlineSmall,
        iconTheme: IconThemeData(color: c.ink),
      ),
      cardTheme: CardThemeData(
        color: c.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: radii.cardBorder,
          side: BorderSide(color: c.line),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: minSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: minSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
          elevation: 0,
          backgroundColor: c.primarySoft,
          foregroundColor: brightness == Brightness.dark ? c.ink : c.primary,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: minSize,
          padding: buttonPadding,
          shape: buttonShape,
          textStyle: buttonText,
          foregroundColor: c.ink,
          side: BorderSide(color: c.outline),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: minSize,
          shape: buttonShape,
          textStyle: buttonText,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: minSize),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: c.primary,
        foregroundColor: c.onPrimary,
        elevation: 2,
        focusElevation: 2,
        hoverElevation: 3,
        highlightElevation: 3,
        shape: RoundedRectangleBorder(borderRadius: radii.cardBorder),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: c.surface2,
        contentPadding: EdgeInsetsDirectional.symmetric(
          horizontal: space.x4,
          vertical: space.x3,
        ),
        hintStyle: text.bodyLarge?.copyWith(color: c.inkMuted),
        labelStyle: text.bodyMedium?.copyWith(color: c.inkMuted),
        border: OutlineInputBorder(
          borderRadius: radii.fieldBorder,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: radii.fieldBorder,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: radii.fieldBorder,
          borderSide: BorderSide(color: c.primary, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: radii.fieldBorder,
          borderSide: BorderSide(color: c.error, width: 1.5),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: radii.fieldBorder,
          borderSide: BorderSide(color: c.error, width: 1.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: c.surface,
        selectedColor: c.primarySoft,
        disabledColor: c.surface2,
        checkmarkColor: brightness == Brightness.dark ? c.ink : c.primary,
        labelStyle: text.labelMedium,
        side: BorderSide(color: c.line),
        shape: RoundedRectangleBorder(borderRadius: radii.chipBorder),
        padding: EdgeInsetsDirectional.symmetric(
          horizontal: space.x2,
          vertical: space.x1,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          minimumSize: minSize,
          selectedBackgroundColor: c.primarySoft,
          selectedForegroundColor: brightness == Brightness.dark
              ? c.ink
              : c.primaryDeep,
          side: BorderSide(color: c.line),
          textStyle: text.labelMedium,
          shape: buttonShape,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.onPrimary : c.inkMuted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? c.primary : c.surface2,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (s) =>
              s.contains(WidgetState.selected) ? Colors.transparent : c.outline,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radii.xs),
        ),
        side: BorderSide(color: c.outline, width: 1.5),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: c.primary,
        linearTrackColor: c.surface2,
        circularTrackColor: c.surface2,
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: c.primary,
        inactiveTrackColor: c.surface2,
        thumbColor: c.primary,
      ),
      // Brand: no Material "pill"; the active tab is the primary-colored icon.
      // (The Fajr dot under it belongs to the nav component, not the theme.)
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        elevation: 0,
        height: 72,
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? c.primary : c.inkMuted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelMedium?.copyWith(
            color: s.contains(WidgetState.selected) ? c.primary : c.inkMuted,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: c.surface,
        showDragHandle: true,
        dragHandleColor: c.outline,
        shape: RoundedRectangleBorder(borderRadius: radii.sheetBorder),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: c.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radii.sheet),
        ),
        titleTextStyle: text.headlineSmall,
        contentTextStyle: text.bodyLarge,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: c.ink,
        contentTextStyle: text.bodyMedium?.copyWith(color: c.bg),
        actionTextColor: brightness == Brightness.dark
            ? Palette.indigo
            : Palette.indigoLight,
        shape: RoundedRectangleBorder(borderRadius: radii.buttonBorder),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: c.inkMuted,
        textColor: c.ink,
        titleTextStyle: text.bodyLarge,
        subtitleTextStyle: text.bodyMedium?.copyWith(color: c.inkMuted),
        shape: RoundedRectangleBorder(borderRadius: radii.buttonBorder),
      ),
      dividerTheme: DividerThemeData(color: c.line, space: 1, thickness: 1),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: c.ink,
          borderRadius: BorderRadius.circular(radii.xs),
        ),
        textStyle: text.labelSmall?.copyWith(color: c.bg),
      ),
      iconTheme: IconThemeData(color: c.ink),
    );
  }
}
