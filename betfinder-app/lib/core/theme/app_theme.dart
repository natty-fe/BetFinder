import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_typography.dart';

/// The mockup's `--radius-s/m/l` tokens. Kept as named constants rather
/// than inline magic numbers (10/16/24) anywhere a BorderRadius is built.
class AppRadius {
  const AppRadius._();
  static const s = 12.0;
  static const m = 20.0;
  static const l = 24.0;
}

class AppTheme {
  const AppTheme._();

  static ThemeData light() => _build(AppColors.light, Brightness.light);
  static ThemeData dark() => _build(AppColors.dark, Brightness.dark);

  static ThemeData _build(AppColors colors, Brightness brightness) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: colors.primary,
      brightness: brightness,
      primary: colors.primary,
      secondary: colors.primary,
      surface: colors.surface,
      error: colors.danger,
      onPrimary: colors.onPrimary,
      onSecondary: colors.onPrimary,
      onSurface: colors.ink,
      onError: colors.onDanger,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: colors.bg,
      textTheme: AppTypography.textTheme(colors.ink, colors.inkSoft),
      extensions: [colors],
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
          disabledBackgroundColor: colors.primary.withValues(alpha: 0.5),
          disabledForegroundColor: colors.onPrimary.withValues(alpha: 0.7),
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
          overlayColor: colors.primaryHover.withValues(alpha: 0.14),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.s)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: colors.ink,
          side: BorderSide(color: colors.line),
          minimumSize: const Size(44, 44),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
          overlayColor: colors.surface2,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.s)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: colors.primary,
          minimumSize: const Size(44, 44),
          textStyle: const TextStyle(fontWeight: FontWeight.w600),
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(foregroundColor: colors.primary),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: colors.glassBg,
        indicatorColor: colors.primaryPale,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          return IconThemeData(
            color: states.contains(WidgetState.selected)
                ? colors.primary
                : colors.inkSoft,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          return TextStyle(
            color: states.contains(WidgetState.selected)
                ? colors.primary
                : colors.inkSoft,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w800
                : FontWeight.w600,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: colors.surface2,
        labelStyle: TextStyle(color: colors.inkSoft),
        hintStyle: TextStyle(color: colors.inkSoft),
        prefixIconColor: colors.inkSoft,
        suffixIconColor: colors.inkSoft,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.s),
          borderSide: BorderSide(color: colors.line),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.s),
          borderSide: BorderSide(color: colors.line),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.s),
          borderSide: BorderSide(color: colors.focusRing, width: 3),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.s),
          borderSide: BorderSide(color: colors.danger),
        ),
      ),
      cardTheme: CardThemeData(
        color: colors.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.m),
          side: BorderSide(color: colors.line),
        ),
      ),
      dividerTheme: DividerThemeData(color: colors.line, thickness: 1),
    );
  }
}
