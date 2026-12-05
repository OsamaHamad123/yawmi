import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

/// Light + dark themes built from the Yawmi palette.
abstract final class AppTheme {
  static const radius = 18.0;
  static const minTouch = 48.0;

  static ThemeData light() => _build(
        brightness: Brightness.light,
        primary: AppColors.teal,
        secondary: AppColors.coral,
        background: AppColors.sand,
        surface: AppColors.surface,
        ink: AppColors.ink,
        muted: AppColors.muted,
        line: AppColors.line,
      );

  static ThemeData dark() => _build(
        brightness: Brightness.dark,
        primary: AppColors.tealDark,
        secondary: AppColors.coralDark,
        background: AppColors.sandDark,
        surface: AppColors.surfaceDark,
        ink: AppColors.inkDark,
        muted: AppColors.mutedDark,
        line: AppColors.lineDark,
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color primary,
    required Color secondary,
    required Color background,
    required Color surface,
    required Color ink,
    required Color muted,
    required Color line,
  }) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: primary,
      onPrimary: isDark ? AppColors.sandDark : Colors.white,
      secondary: secondary,
      onSecondary: Colors.white,
      error: secondary,
      onError: Colors.white,
      surface: surface,
      onSurface: ink,
      onSurfaceVariant: muted,
      outline: line,
      outlineVariant: line,
      surfaceContainerHighest: isDark ? const Color(0xFF222A27) : const Color(0xFFF1EEE7),
      primaryContainer: isDark ? const Color(0xFF173B36) : const Color(0xFFE6F0EE),
      onPrimaryContainer: primary,
    );
    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      brightness: brightness,
    );
    final textTheme = GoogleFonts.readexProTextTheme(base.textTheme).apply(
      bodyColor: ink,
      displayColor: ink,
    );
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(radius));
    return base.copyWith(
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: shape,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(minTouch, minTouch),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(minTouch, minTouch),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: line, width: 1.5),
        ),
      ),
      chipTheme: base.chipTheme.copyWith(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        side: BorderSide(color: line, width: 1.5),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: surface,
        indicatorColor: scheme.primaryContainer,
        height: 72,
        labelTextStyle: WidgetStatePropertyAll(textTheme.labelMedium),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: DividerThemeData(color: line, space: 1),
    );
  }
}
