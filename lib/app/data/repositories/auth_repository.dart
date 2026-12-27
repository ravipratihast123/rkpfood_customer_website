import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart' hide Response;
import '../../core/constants/api_constants.dart';
import '../../core/constants/app_constants.dart';
import '../../services/api_client.dart';

class AuthNetworkException implements Exception {
  final String message;
  AuthNetworkException([this.message = 'Network unavailable']);
  @override
  String toString() => message;
}

class AuthRejectedException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;
  AuthRejectedException(this.message, {this.statusCode, this.code});
  @override
  String toString() => message;
}

class AuthRepository {
  ApiClient get _api => Get.find<ApiClient>();

  String get _baseUrl {
    final bool useLocalhost = kIsWeb ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux;
    return useLocalhost ? ApiConstants.webBaseUrl : ApiConstants.baseUrl;
  }

  Dio _createPlainDio() {
    return Dio(BaseOptions(
      baseUrl: _api.dio.options.baseUrl.isNotEmpty
          ? _api.dio.options.baseUrl
          : _baseUrl,
      connectTimeout: AppConstants.apiTimeout,
      receiveTimeout: AppConstants.apiTimeout,
      sendTimeout: AppConstants.apiTimeout,
      headers: const {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));
  }

  bool isNetworkError(DioException e) {
    return e.type == DioExceptionType.connectionError ||
        e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.error is SocketException ||
        e.response == null;
  }

  String extractErrorMessage(DioException e, {String fallback = 'Request failed'}) {
    final data = e.response?.data;
    if (data is Map && data['message'] != null) {
      return data['message'].toString();
    }
    return e.message ?? fallback;
  }

  Future<Map<String, dynamic>> register(Map<String, dynamic> payload) async {
    final response = await _api.post(ApiConstants.register, data: payload);
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> loginWithEmail({
    required String email,
    required String password,
    String? fcmToken,
    String? deviceInfo,
  }) async {
    final response = await _api.post(
      ApiConstants.login,
      data: {
        'email': email,
        'password': password,
        if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
        if (deviceInfo != null && deviceInfo.isNotEmpty) 'deviceInfo': deviceInfo,
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> loginWithFirebase({
    required String firebaseToken,
    String? fcmToken,
    String? deviceInfo,
  }) async {
    final response = await _api.post(
      ApiConstants.firebaseLogin,
      data: {
        'firebaseToken': firebaseToken,
        if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
        if (deviceInfo != null && deviceInfo.isNotEmpty) 'deviceInfo': deviceInfo,
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  /// Calls /auth/refresh via an isolated Dio instance so the auth interceptor
  /// never deadlocks or re-triggers refresh loops.
  Future<Map<String, dynamic>> refreshSessionToken({
    required String refreshToken,
    String? deviceInfo,
  }) async {
    final client = _createPlainDio();
    try {
      final response = await client.post(
        ApiConstants.refresh,
        data: {
          'refreshToken': refreshToken,
          if (deviceInfo != null && deviceInfo.isNotEmpty) 'deviceInfo': deviceInfo,
        },
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      if (isNetworkError(e)) {
        throw AuthNetworkException(e.message ?? 'Network error during refresh');
      }
      final status = e.response?.statusCode;
      if (status == 401 || status == 403) {
        final code = e.response?.data is Map ? e.response?.data['code']?.toString() : null;
        throw AuthRejectedException(
          extractErrorMessage(e, fallback: 'Refresh token revoked or expired'),
          statusCode: status,
          code: code,
        );
      }
      rethrow;
    }
  }

  /// Validates the current access token against GET /api/v1/auth/me and returns
  /// verified user profile, role, and permissions.
  Future<Map<String, dynamic>> fetchMe({String? accessToken}) async {
    try {
      final response = await _api.get(
        ApiConstants.me,
        options: accessToken != null
            ? Options(headers: {'Authorization': 'Bearer $accessToken'})
            : null,
      );
      return Map<String, dynamic>.from(response.data as Map);
    } on DioException catch (e) {
      if (isNetworkError(e)) {
        throw AuthNetworkException(e.message ?? 'Offline during session verification');
      }
      final status = e.response?.statusCode;
      if (status == 401 || status == 403) {
        final code = e.response?.data is Map ? e.response?.data['code']?.toString() : null;
        throw AuthRejectedException(
          extractErrorMessage(e, fallback: 'Session unauthorized'),
          statusCode: status,
          code: code,
        );
      }
      rethrow;
    }
  }

  Future<Map<String, dynamic>> fetchProfile() async {
    final response = await _api.get(ApiConstants.profile);
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<void> logout({
    String? accessToken,
    String? refreshToken,
    String? sessionId,
    String? fcmToken,
    bool allDevices = false,
  }) async {
    final client = _createPlainDio();
    await client.post(
      ApiConstants.logout,
      data: {
        if (refreshToken != null && refreshToken.isNotEmpty) 'refreshToken': refreshToken,
        if (sessionId != null && sessionId.isNotEmpty) 'sessionId': sessionId,
        if (fcmToken != null && fcmToken.isNotEmpty) 'fcmToken': fcmToken,
        if (allDevices) 'allDevices': true,
      },
      options: Options(
        headers: accessToken != null && accessToken.isNotEmpty
            ? {'Authorization': 'Bearer $accessToken'}
            : null,
      ),
    );
  }

  Future<Map<String, dynamic>> forgotPassword(String email) async {
    final response = await _api.post(
      ApiConstants.forgotPassword,
      data: {'email': email},
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<void> updateFcmToken(String fcmToken) async {
    await _api.post(ApiConstants.updateFcmToken, data: {'fcmToken': fcmToken});
  }
}
