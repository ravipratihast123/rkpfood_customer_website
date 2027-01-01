import 'package:flutter/material.dart';

/// Locale normalization and defaults shared by all R.K.P Food applications.
class LocaleService {
  static const String defaultCode = 'hi';
  static const String englishCode = 'en';
  static const String storageKey = 'app_language_code';

  static const Locale hindiLocale = Locale('hi', 'IN');
  static const Locale englishLocale = Locale('en', 'US');

  /// Accepts 'hi', 'hi_IN', 'hi-IN', 'en', 'en_US' and returns 'hi' or 'en'.
  static String? normalize(dynamic value) {
    final raw = value?.toString().trim().toLowerCase().replaceAll('-', '_');
    if (raw == null || raw.isEmpty) return null;
    if (raw == 'hi' || raw.startsWith('hi_')) return 'hi';
    if (raw == 'en' || raw.startsWith('en_')) return 'en';
    return null;
  }

  static String resolveCode(dynamic value) => normalize(value) ?? defaultCode;

  static Locale localeFor(String code) =>
      resolveCode(code) == englishCode ? englishLocale : hindiLocale;

  static String displayName(String code) =>
      resolveCode(code) == englishCode ? 'English' : 'हिन्दी';
}
