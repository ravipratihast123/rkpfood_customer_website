import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../services/locale_service.dart';

/// Global GetX language controller. Default language is Hindi (hi_IN).
/// The selected language is saved locally and restored on the next launch.
class LocaleController extends GetxService {
  final RxString languageCode = LocaleService.defaultCode.obs;
  GetStorage? _box;

  /// Optional hook for apps that sync the preference with their backend.
  Future<void> Function(String code)? onLanguageChanged;

  Locale get locale => LocaleService.localeFor(languageCode.value);
  bool get isHindi => languageCode.value == 'hi';

  GetStorage get _storage {
    try {
      _box ??= GetStorage();
    } catch (_) {
      // GetStorage may not be initialized in unit tests.
    }
    return _box ?? GetStorage();
  }

  @override
  void onInit() {
    super.onInit();
    final saved = readSavedCode();
    languageCode.value = LocaleService.resolveCode(saved);
    applyLocale(languageCode.value, updateGetx: false);
  }

  String? readSavedCode() {
    try {
      return LocaleService.normalize(_storage.read(LocaleService.storageKey));
    } catch (_) {
      return null;
    }
  }

  Future<void> changeLanguage(String code) async {
    final normalized = LocaleService.resolveCode(code);
    if (languageCode.value == normalized) {
      applyLocale(normalized);
      return;
    }
    languageCode.value = normalized;
    try {
      await _storage.write(LocaleService.storageKey, normalized);
    } catch (_) {
      // Keep the in-memory locale working even if storage fails.
    }
    applyLocale(normalized);
    try {
      await onLanguageChanged?.call(normalized);
    } catch (_) {
      // Backend preference sync must never block the UI change.
    }
  }

  void applyLocale(String code, {bool updateGetx = true}) {
    final target = LocaleService.localeFor(code);
    if (updateGetx) {
      try {
        Get.updateLocale(target);
      } catch (_) {
        // GetMaterialApp may not be mounted yet.
      }
    }
  }
}
