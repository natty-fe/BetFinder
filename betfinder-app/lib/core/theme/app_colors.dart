import 'package:flutter/material.dart';

/// Mirrors the CSS custom properties from the HTML mockup's `:root`
/// (and `html.dark` override) almost 1:1. Kept as a [ThemeExtension]
/// rather than mapped onto Material's ColorScheme roles because several
/// of these are semantic (success/danger/verified) with no clean
/// Material equivalent, and squeezing them into primary/secondary/
/// tertiary would make future readers guess what each role "really"
/// means. Access via `Theme.of(context).extension<AppColors>()!`, or the
/// `context.colors` extension method added at the bottom of this file.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  final Color bg;
  final Color primary;
  final Color primaryLight;
  final Color primaryPale;
  final Color accent;
  final Color accentDeep;
  final Color surface;
  final Color ink;
  final Color inkSoft;
  final Color inkFaint;
  final Color line;
  final Color success;
  final Color successPale;
  final Color danger;
  final Color dangerPale;
  final Color verified;

  const AppColors({
    required this.bg,
    required this.primary,
    required this.primaryLight,
    required this.primaryPale,
    required this.accent,
    required this.accentDeep,
    required this.surface,
    required this.ink,
    required this.inkSoft,
    required this.inkFaint,
    required this.line,
    required this.success,
    required this.successPale,
    required this.danger,
    required this.dangerPale,
    required this.verified,
  });

  static const light = AppColors(
    bg: Color(0xFFF6F5F1),
    primary: Color(0xFF163832),
    primaryLight: Color(0xFF2D5F52),
    primaryPale: Color(0xFFE7EFEC),
    accent: Color(0xFFE8A33D),
    accentDeep: Color(0xFFC97829),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF16211F),
    inkSoft: Color(0xFF5C6B66),
    inkFaint: Color(0xFF94A19C),
    line: Color(0xFFE4E2D9),
    success: Color(0xFF2F855A),
    successPale: Color(0xFFE7F3EC),
    danger: Color(0xFFC0392B),
    dangerPale: Color(0xFFFBEAE8),
    verified: Color(0xFF1B6F5C),
  );

  static const dark = AppColors(
    bg: Color(0xFF0F1715),
    primary: Color(0xFF163832),
    primaryLight: Color(0xFF2D5F52),
    primaryPale: Color(0xFF1B2A26),
    accent: Color(0xFFE8A33D),
    accentDeep: Color(0xFFC97829),
    surface: Color(0xFF17221F),
    ink: Color(0xFFF1F3F0),
    inkSoft: Color(0xFFA9B5B0),
    inkFaint: Color(0xFF657069),
    line: Color(0xFF26332F),
    success: Color(0xFF2F855A),
    successPale: Color(0xFF12261D),
    danger: Color(0xFFC0392B),
    dangerPale: Color(0xFF2A1A18),
    verified: Color(0xFF1B6F5C),
  );

  @override
  AppColors copyWith({
    Color? bg,
    Color? primary,
    Color? primaryLight,
    Color? primaryPale,
    Color? accent,
    Color? accentDeep,
    Color? surface,
    Color? ink,
    Color? inkSoft,
    Color? inkFaint,
    Color? line,
    Color? success,
    Color? successPale,
    Color? danger,
    Color? dangerPale,
    Color? verified,
  }) {
    return AppColors(
      bg: bg ?? this.bg,
      primary: primary ?? this.primary,
      primaryLight: primaryLight ?? this.primaryLight,
      primaryPale: primaryPale ?? this.primaryPale,
      accent: accent ?? this.accent,
      accentDeep: accentDeep ?? this.accentDeep,
      surface: surface ?? this.surface,
      ink: ink ?? this.ink,
      inkSoft: inkSoft ?? this.inkSoft,
      inkFaint: inkFaint ?? this.inkFaint,
      line: line ?? this.line,
      success: success ?? this.success,
      successPale: successPale ?? this.successPale,
      danger: danger ?? this.danger,
      dangerPale: dangerPale ?? this.dangerPale,
      verified: verified ?? this.verified,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      bg: Color.lerp(bg, other.bg, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      primaryLight: Color.lerp(primaryLight, other.primaryLight, t)!,
      primaryPale: Color.lerp(primaryPale, other.primaryPale, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      accentDeep: Color.lerp(accentDeep, other.accentDeep, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkSoft: Color.lerp(inkSoft, other.inkSoft, t)!,
      inkFaint: Color.lerp(inkFaint, other.inkFaint, t)!,
      line: Color.lerp(line, other.line, t)!,
      success: Color.lerp(success, other.success, t)!,
      successPale: Color.lerp(successPale, other.successPale, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      dangerPale: Color.lerp(dangerPale, other.dangerPale, t)!,
      verified: Color.lerp(verified, other.verified, t)!,
    );
  }
}

/// `context.colors.primary` instead of the more verbose
/// `Theme.of(context).extension<AppColors>()!.primary` at every call site.
extension AppColorsX on BuildContext {
  AppColors get colors => Theme.of(this).extension<AppColors>()!;
}
