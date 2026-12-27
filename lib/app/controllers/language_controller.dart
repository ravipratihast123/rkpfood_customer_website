import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import '../services/api_client.dart';

class LanguageController extends GetxController {
  final ApiClient _api = Get.find<ApiClient>();
  final _box = GetStorage();

  static const String storageKey = 'preferred_language';

  final RxString languageCode = 'en'.obs;
  final RxList<Map<String, dynamic>> enabledLanguages = <Map<String, dynamic>>[].obs;

  @override
  void onInit() {
    super.onInit();
    _restore();
    _fetchEnabledLanguages();
  }

  void _restore() {
    try {
      final saved = _box.read(storageKey)?.toString();
      if (saved != null && saved.isNotEmpty) {
        languageCode.value = saved;
      } else {
        languageCode.value = 'en';
      }
    } catch (_) {
      languageCode.value = 'en';
    }
    _applyLocale(languageCode.value);
  }

  Future<void> _fetchEnabledLanguages() async {
    try {
      final res = await _api.get('/languages/enabled');
      final data = res.data is Map ? (res.data['data'] ?? res.data) : res.data;
      if (data is List) {
        enabledLanguages.assignAll(data.map((e) => Map<String, dynamic>.from(e as Map)).toList());
      }
    } catch (_) {
      // Keep local preference working if the API is unavailable.
    }
  }

  Future<void> changeLanguage(String code) async {
    final normalized = code.trim().toLowerCase();
    if (normalized.isEmpty) return;
    languageCode.value = normalized;
    try {
      _box.write(storageKey, normalized);
    } catch (_) {
      // Ignore storage failures.
    }
    _applyLocale(normalized);
    await _syncBackend(normalized);
  }

  void _applyLocale(String code) {
    final locale = code == 'hi'
        ? const Locale('hi', 'IN')
        : const Locale('en', 'US');
    try {
      Get.updateLocale(locale);
    } catch (_) {
      // Ignore locale update failures.
    }
  }

  Future<void> _syncBackend(String code) async {
    try {
      await _api.put('/auth/language-preference', data: {'language': code});
    } catch (_) {
      // Keep the local preference if sync fails.
    }
  }
}
