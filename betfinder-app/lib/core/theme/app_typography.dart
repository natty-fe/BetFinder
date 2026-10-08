import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Maps the mockup's three-font system:
/// - Fraunces (display serif) → headings, the kind of large price/title
///   text that should feel editorial rather than generic app UI.
/// - Manrope (body sans) → everything else: body text, labels, buttons.
/// - IBM Plex Mono → used sparingly in the mockup for numeric/technical
///   values; wired here as `labelSmall` isn't quite right for it, so we
///   expose it as a standalone style rather than forcing it into a
///   TextTheme slot. See [monoLabel] below.
class AppTypography {
  const AppTypography._();

  static TextTheme textTheme(Color inkColor, Color inkSoftColor) {
    final base = GoogleFonts.manropeTextTheme();
    final display = GoogleFonts.frauncesTextTheme();

    return base.copyWith(
      displayLarge: display.displayLarge
          ?.copyWith(color: inkColor, fontWeight: FontWeight.w600),
      displayMedium: display.displayMedium
          ?.copyWith(color: inkColor, fontWeight: FontWeight.w600),
      headlineLarge: display.headlineLarge
          ?.copyWith(color: inkColor, fontWeight: FontWeight.w600),
      headlineMedium: display.headlineMedium
          ?.copyWith(color: inkColor, fontWeight: FontWeight.w600),
      headlineSmall: display.headlineSmall
          ?.copyWith(color: inkColor, fontWeight: FontWeight.w600),
      titleLarge: base.titleLarge
          ?.copyWith(color: inkColor, fontWeight: FontWeight.w700),
      titleMedium: base.titleMedium
          ?.copyWith(color: inkColor, fontWeight: FontWeight.w600),
      titleSmall: base.titleSmall
          ?.copyWith(color: inkColor, fontWeight: FontWeight.w600),
      bodyLarge: base.bodyLarge?.copyWith(
        color: inkColor,
        fontSize: 16,
        height: 1.5,
      ),
      bodyMedium: base.bodyMedium?.copyWith(
        color: inkSoftColor,
        fontSize: 16,
        height: 1.5,
      ),
      bodySmall: base.bodySmall?.copyWith(
        color: inkSoftColor,
        fontSize: 14,
        height: 1.4,
      ),
      labelLarge: base.labelLarge
          ?.copyWith(color: inkColor, fontWeight: FontWeight.w600),
    );
  }

  /// For the mono/technical bits the mockup uses IBM Plex Mono for
  /// (e.g. reference codes, coordinates) — not part of the standard
  /// TextTheme roles, so used directly where needed:
  /// `Text('...', style: AppTypography.monoLabel(context.colors.inkSoft))`.
  static TextStyle monoLabel(Color color) {
    return GoogleFonts.ibmPlexMono(
        fontSize: 12.5, fontWeight: FontWeight.w500, color: color);
  }
}
