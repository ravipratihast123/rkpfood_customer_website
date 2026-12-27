import 'package:flutter/material.dart';

/// Brand + semantic design tokens.
///
/// [AppPalette] carries every surface/text token that changes between light and
/// dark mode. Widgets should read `context.palette` for those; the static
/// constants below are brand accents that stay identical in both modes.
class AppColors {
  // Brand
  static const primary = Color(0xFF4F46E5);
  static const primaryLight = Color(0xFF7C74F5);
  static const primaryDark = Color(0xFF3730A3);
  static const secondary = Color(0xFFF97316);
  static const accent = Color(0xFF06B6D4);

  // Legacy tokens (light values) kept for screens not yet migrated.
  static const background = Color(0xFFF6F7FB);
  static const surface = Colors.white;
  static const inputFill = Color(0xFFF1F2F8);

  static const textPrimary = Color(0xFF0F172A);
  static const textSecondary = Color(0xFF64748B);
  static const textHint = Color(0xFF94A3B8);

  static const success = Color(0xFF16A34A);
  static const warning = Color(0xFFF59E0B);
  static const error = Color(0xFFEF4444);
  static const info = Color(0xFF2563EB);

  static const divider = Color(0xFFE9EBF3);
  static const border = Color(0xFFE2E5EF);

  static const shimmerBase = Color(0xFFE9EBF3);
  static const shimmerHighlight = Color(0xFFF7F8FC);

  static const starFilled = Color(0xFFF59E0B);
  static const starEmpty = Color(0xFFE2E8F0);

  static const discount = Color(0xFFE11D48);
  static const freeShipping = Color(0xFF16A34A);

  /// Soft premium shadow used on cards and sticky bars.
  static List<BoxShadow> softShadow(Brightness brightness) => [
        BoxShadow(
          color: brightness == Brightness.dark
              ? Colors.black.withValues(alpha: 0.45)
              : const Color(0xFF0F172A).withValues(alpha: 0.06),
          blurRadius: 22,
          offset: const Offset(0, 8),
        ),
      ];
}

@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.surfaceSunken,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.textHint,
    required this.primarySoft,
    required this.shimmerBase,
    required this.shimmerHighlight,
    required this.onPrimary,
    required this.dealSoft,
    required this.successSoft,
    required this.ratingSoft,
  });

  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color surfaceSunken;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color textHint;
  final Color primarySoft;
  final Color shimmerBase;
  final Color shimmerHighlight;
  final Color onPrimary;
  final Color dealSoft;
  final Color successSoft;
  final Color ratingSoft;

  static const light = AppPalette(
    background: Color(0xFFF6F7FB),
    surface: Colors.white,
    surfaceAlt: Color(0xFFF1F2F8),
    surfaceSunken: Color(0xFFEAECF5),
    border: Color(0xFFE6E8F1),
    textPrimary: Color(0xFF0F172A),
    textSecondary: Color(0xFF64748B),
    textHint: Color(0xFF94A3B8),
    primarySoft: Color(0xFFEDEBFF),
    shimmerBase: Color(0xFFE9EBF3),
    shimmerHighlight: Color(0xFFF7F8FC),
    onPrimary: Colors.white,
    dealSoft: Color(0xFFFFEDE4),
    successSoft: Color(0xFFE7F7ED),
    ratingSoft: Color(0xFFFFF4E0),
  );

  static const dark = AppPalette(
    background: Color(0xFF0B0D14),
    surface: Color(0xFF151824),
    surfaceAlt: Color(0xFF1C2030),
    surfaceSunken: Color(0xFF232838),
    border: Color(0xFF272C3D),
    textPrimary: Color(0xFFF4F6FB),
    textSecondary: Color(0xFFA3ACC2),
    textHint: Color(0xFF7C869D),
    primarySoft: Color(0xFF262247),
    shimmerBase: Color(0xFF1B1F2D),
    shimmerHighlight: Color(0xFF262B3C),
    onPrimary: Colors.white,
    dealSoft: Color(0xFF33211B),
    successSoft: Color(0xFF15291F),
    ratingSoft: Color(0xFF322718),
  );

  static AppPalette of(BuildContext context) =>
      Theme.of(context).extension<AppPalette>() ?? light;

  @override
  AppPalette copyWith({
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? surfaceSunken,
    Color? border,
    Color? textPrimary,
    Color? textSecondary,
    Color? textHint,
    Color? primarySoft,
    Color? shimmerBase,
    Color? shimmerHighlight,
    Color? onPrimary,
    Color? dealSoft,
    Color? successSoft,
    Color? ratingSoft,
  }) {
    return AppPalette(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      surfaceSunken: surfaceSunken ?? this.surfaceSunken,
      border: border ?? this.border,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textHint: textHint ?? this.textHint,
      primarySoft: primarySoft ?? this.primarySoft,
      shimmerBase: shimmerBase ?? this.shimmerBase,
      shimmerHighlight: shimmerHighlight ?? this.shimmerHighlight,
      onPrimary: onPrimary ?? this.onPrimary,
      dealSoft: dealSoft ?? this.dealSoft,
      successSoft: successSoft ?? this.successSoft,
      ratingSoft: ratingSoft ?? this.ratingSoft,
    );
  }

  @override
  AppPalette lerp(ThemeExtension<AppPalette>? other, double t) {
    if (other is! AppPalette) return this;
    return AppPalette(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceAlt: Color.lerp(surfaceAlt, other.surfaceAlt, t)!,
      surfaceSunken: Color.lerp(surfaceSunken, other.surfaceSunken, t)!,
      border: Color.lerp(border, other.border, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textHint: Color.lerp(textHint, other.textHint, t)!,
      primarySoft: Color.lerp(primarySoft, other.primarySoft, t)!,
      shimmerBase: Color.lerp(shimmerBase, other.shimmerBase, t)!,
      shimmerHighlight: Color.lerp(shimmerHighlight, other.shimmerHighlight, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      dealSoft: Color.lerp(dealSoft, other.dealSoft, t)!,
      successSoft: Color.lerp(successSoft, other.successSoft, t)!,
      ratingSoft: Color.lerp(ratingSoft, other.ratingSoft, t)!,
    );
  }
}

extension AppPaletteContext on BuildContext {
  AppPalette get palette => AppPalette.of(this);

  ColorScheme get colors => Theme.of(this).colorScheme;

  TextTheme get texts => Theme.of(this).textTheme;
}
