import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get/get.dart';
import '../core/constants/app_constants.dart';

/// Encrypted credential storage backed by flutter_secure_storage.
/// Never stores raw passwords; isolates sensitive tokens from plain GetStorage.
class SecureStorageService extends GetxService {
  static const AndroidOptions _androidOptions = AndroidOptions(
    encryptedSharedPreferences: true,
  );

  final FlutterSecureStorage _storage = const FlutterSecureStorage(
    aOptions: _androidOptions,
  );

  Future<String?> getAccessToken() async {
    try {
      return await _storage.read(key: AppConstants.tokenKey);
    } catch (e) {
      debugPrint('SecureStorage read token note: $e');
      return null;
    }
  }

  Future<void> setAccessToken(String token) async {
    await _storage.write(key: AppConstants.tokenKey, value: token);
  }

  Future<void> removeAccessToken() async {
    try {
      await _storage.delete(key: AppConstants.tokenKey);
    } catch (_) {}
  }

  Future<String?> getRefreshToken() async {
    try {
      return await _storage.read(key: AppConstants.refreshTokenKey);
    } catch (e) {
      debugPrint('SecureStorage read refresh token note: $e');
      return null;
    }
  }

  Future<void> setRefreshToken(String token) async {
    await _storage.write(key: AppConstants.refreshTokenKey, value: token);
  }

  Future<void> removeRefreshToken() async {
    try {
      await _storage.delete(key: AppConstants.refreshTokenKey);
    } catch (_) {}
  }

  Future<String?> getSessionId() async {
    try {
      return await _storage.read(key: AppConstants.sessionIdKey);
    } catch (_) {
      return null;
    }
  }

  Future<void> setSessionId(String sessionId) async {
    await _storage.write(key: AppConstants.sessionIdKey, value: sessionId);
  }

  Future<void> removeSessionId() async {
    try {
      await _storage.delete(key: AppConstants.sessionIdKey);
    } catch (_) {}
  }

  Future<Map<String, dynamic>?> getSessionMetadata() async {
    try {
      final raw = await _storage.read(key: AppConstants.sessionMetaKey);
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return null;
  }

  Future<void> setSessionMetadata(Map<String, dynamic> metadata) async {
    await _storage.write(
      key: AppConstants.sessionMetaKey,
      value: jsonEncode(metadata),
    );
  }

  Future<void> clearSession() async {
    await removeAccessToken();
    await removeRefreshToken();
    await removeSessionId();
    try {
      await _storage.delete(key: AppConstants.sessionMetaKey);
    } catch (_) {}
  }
}
