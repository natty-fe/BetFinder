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
  final Color primaryHover;
  final Color primaryLight;
  final Color primaryPale;
  final Color surface2;
  final Color onPrimary;
  final Color onDanger;
  final Color focusRing;
  final Color glassBg;
  final Color glassBorder;
  final Color shadow;
  final double glassBlur;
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
    required this.primaryHover,
    required this.primaryLight,
    required this.primaryPale,
    required this.surface2,
    required this.onPrimary,
    required this.onDanger,
    required this.focusRing,
    required this.glassBg,
    required this.glassBorder,
    required this.shadow,
    required this.glassBlur,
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
    bg: Color(0xFFF7F6F2),
    primary: Color(0xFF234A2F),
    primaryHover: Color(0xFF1B3A25),
    primaryLight: Color(0xFF1B3A25),
    primaryPale: Color(0xFFE4EDE3),
    surface2: Color(0xFFF1F0EA),
    onPrimary: Color(0xFFFFFFFF),
    onDanger: Color(0xFFFFFFFF),
    focusRing: Color(0x66234A2F),
    glassBg: Color(0xB8FFFFFF),
    glassBorder: Color(0x99FFFFFF),
    shadow: Color(0x141B2A1F),
    glassBlur: 16,
    accent: Color(0xFF234A2F),
    accentDeep: Color(0xFF1B3A25),
    surface: Color(0xFFFFFFFF),
    ink: Color(0xFF1B2A1F),
    inkSoft: Color(0xFF5B6558),
    inkFaint: Color(0xFF5B6558),
    line: Color(0xFFE3E1D8),
    success: Color(0xFF2F855A),
    successPale: Color(0xFFE2F1E6),
    danger: Color(0xFFB3261E),
    dangerPale: Color(0xFFFBE9E7),
    verified: Color(0xFF234A2F),
  );

  static const dark = AppColors(
    bg: Color(0xFF0E1411),
    primary: Color(0xFF7FD1A0),
    primaryHover: Color(0xFF98DDB3),
    primaryLight: Color(0xFF98DDB3),
    primaryPale: Color(0xFF1F3A2A),
    surface2: Color(0xFF1C2620),
    onPrimary: Color(0xFF08210F),
    onDanger: Color(0xFF2A0704),
    focusRing: Color(0x807FD1A0),
    glassBg: Color(0xB8151D18),
    glassBorder: Color(0x14FFFFFF),
    shadow: Color(0x73000000),
    glassBlur: 16,
    accent: Color(0xFF7FD1A0),
    accentDeep: Color(0xFF98DDB3),
    surface: Color(0xFF151D18),
    ink: Color(0xFFEAF1EC),
    inkSoft: Color(0xFFA3B2A8),
    inkFaint: Color(0xFFA3B2A8),
    line: Color(0xFF2A362F),
    success: Color(0xFF7FD1A0),
    successPale: Color(0xFF1F3A2A),
    danger: Color(0xFFFF8A80),
    dangerPale: Color(0xFF3A1B19),
    verified: Color(0xFF7FD1A0),
  );

  @override
  AppColors copyWith({
    Color? bg,
    Color? primary,
    Color? primaryHover,
    Color? primaryLight,
    Color? primaryPale,
    Color? surface2,
    Color? onPrimary,
    Color? onDanger,
    Color? focusRing,
    Color? glassBg,
    Color? glassBorder,
    Color? shadow,
    double? glassBlur,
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
      primaryHover: primaryHover ?? this.primaryHover,
      primaryLight: primaryLight ?? this.primaryLight,
      primaryPale: primaryPale ?? this.primaryPale,
      surface2: surface2 ?? this.surface2,
      onPrimary: onPrimary ?? this.onPrimary,
      onDanger: onDanger ?? this.onDanger,
      focusRing: focusRing ?? this.focusRing,
      glassBg: glassBg ?? this.glassBg,
      glassBorder: glassBorder ?? this.glassBorder,
      shadow: shadow ?? this.shadow,
      glassBlur: glassBlur ?? this.glassBlur,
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
      primaryHover: Color.lerp(primaryHover, other.primaryHover, t)!,
      primaryLight: Color.lerp(primaryLight, other.primaryLight, t)!,
      primaryPale: Color.lerp(primaryPale, other.primaryPale, t)!,
      surface2: Color.lerp(surface2, other.surface2, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      onDanger: Color.lerp(onDanger, other.onDanger, t)!,
      focusRing: Color.lerp(focusRing, other.focusRing, t)!,
      glassBg: Color.lerp(glassBg, other.glassBg, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      glassBlur: glassBlur + (other.glassBlur - glassBlur) * t,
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
