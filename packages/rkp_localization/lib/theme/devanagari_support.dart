import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

/// Shared Material delegates so Hindi system widgets and Devanagari text render
/// correctly on Android, iOS and Flutter Web.
class RkpLocaleSupport {
  static const List<Locale> supportedLocales = [
    Locale('hi', 'IN'),
    Locale('en', 'US'),
  ];

  static const List<LocalizationsDelegate<dynamic>> delegates = [
    GlobalMaterialLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
  ];

  /// Fallback font stack for mixed Hindi and English text.
  static const List<String> devanagariFallback = [
    'Noto Sans Devanagari',
    'Noto Sans',
    'Roboto',
  ];

  /// Apply the Devanagari fallback to an existing Material 3 theme without
  /// changing brand colours, shapes or typography sizes.
  static ThemeData withDevanagari(ThemeData base) {
    TextStyle fallback(TextStyle? style) =>
        (style ?? const TextStyle()).copyWith(fontFamilyFallback: devanagariFallback);
    final textTheme = base.textTheme.copyWith(
      displayLarge: fallback(base.textTheme.displayLarge),
      displayMedium: fallback(base.textTheme.displayMedium),
      displaySmall: fallback(base.textTheme.displaySmall),
      headlineLarge: fallback(base.textTheme.headlineLarge),
      headlineMedium: fallback(base.textTheme.headlineMedium),
      headlineSmall: fallback(base.textTheme.headlineSmall),
      titleLarge: fallback(base.textTheme.titleLarge),
      titleMedium: fallback(base.textTheme.titleMedium),
      titleSmall: fallback(base.textTheme.titleSmall),
      bodyLarge: fallback(base.textTheme.bodyLarge),
      bodyMedium: fallback(base.textTheme.bodyMedium),
      bodySmall: fallback(base.textTheme.bodySmall),
      labelLarge: fallback(base.textTheme.labelLarge),
      labelMedium: fallback(base.textTheme.labelMedium),
      labelSmall: fallback(base.textTheme.labelSmall),
    );
    return base.copyWith(
      textTheme: textTheme,
      primaryTextTheme: base.primaryTextTheme.apply(fontFamilyFallback: devanagariFallback),
    );
  }
}
