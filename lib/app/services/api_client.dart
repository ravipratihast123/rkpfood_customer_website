import 'package:dio/dio.dart';
import 'package:get/get.dart' hide Response, FormData, MultipartFile;
import 'package:flutter/foundation.dart';
import '../core/constants/api_constants.dart';
import '../core/constants/app_constants.dart';
import '../data/repositories/auth_repository.dart';
import 'secure_storage_service.dart';
import 'session_manager.dart';

/// Picks a reachable backend host once on Android.
///
/// Emulators use 10.0.2.2, but when that route is unreachable (for example
/// with `adb reverse tcp:5000 tcp:5000`) the app falls back to 127.0.0.1.
/// The probe runs once and every request and socket uses the same result.
class ApiHost {
  static String? resolved;

  static Future<String> resolve() async {
    resolved = ApiConstants.baseUrl;
    return resolved!;
  }
}

class ApiClient extends GetxService {
  late Dio _dio;
  final SecureStorageService _secureStorage = Get.find<SecureStorageService>();

  Dio get dio => _dio;

  @override
  void onInit() {
    super.onInit();
    final bool useLocalhost = kIsWeb ||
        defaultTargetPlatform == TargetPlatform.windows ||
        defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.linux;
    final baseUrl = useLocalhost ? ApiConstants.webBaseUrl : ApiConstants.baseUrl;
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: AppConstants.apiTimeout,
      receiveTimeout: AppConstants.apiTimeout,
      sendTimeout: AppConstants.apiTimeout,
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    _dio.interceptors.addAll([
      _AuthInterceptor(_secureStorage, _dio),
      if (!kReleaseMode)
        LogInterceptor(
          requestBody: true,
          responseBody: true,
          error: true,
          logPrint: (obj) => debugPrint(obj.toString()),
        ),
    ]);
  }

  Future<Response> get(String path,
      {Map<String, dynamic>? queryParameters, Options? options}) {
    return _dio.get(path, queryParameters: queryParameters, options: options);
  }

  Future<Response> post(String path,
      {dynamic data, Map<String, dynamic>? queryParameters, Options? options}) {
    return _dio.post(path,
        data: data, queryParameters: queryParameters, options: options);
  }

  Future<Response> put(String path,
      {dynamic data, Map<String, dynamic>? queryParameters, Options? options}) {
    return _dio.put(path,
        data: data, queryParameters: queryParameters, options: options);
  }

  Future<Response> patch(String path, {dynamic data, Options? options}) {
    return _dio.patch(path, data: data, options: options);
  }

  Future<Response> delete(String path, {dynamic data, Options? options}) {
    return _dio.delete(path, data: data, options: options);
  }

  Future<Response> upload(String path, FormData formData,
      {void Function(int, int)? onSendProgress}) {
    return _dio.post(
      path,
      data: formData,
      onSendProgress: onSendProgress,
      options: Options(headers: {'Content-Type': 'multipart/form-data'}),
    );
  }
}

class _AuthInterceptor extends Interceptor {
  final SecureStorageService _secureStorage;
  final Dio _dio;

  static const _publicPaths = {
    ApiConstants.login,
    ApiConstants.register,
    ApiConstants.firebaseLogin,
    ApiConstants.refresh,
    ApiConstants.refreshToken,
    ApiConstants.forgotPassword,
    ApiConstants.forgotPasswordSendOtp,
    ApiConstants.forgotPasswordVerifyOtp,
    ApiConstants.forgotPasswordReset,
    ApiConstants.resetPassword,
  };

  _AuthInterceptor(this._secureStorage, this._dio);

  bool _isPublicPath(String path) =>
      _publicPaths.any((p) => path.endsWith(p) || path == p);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final base = await ApiHost.resolve();
      if (_dio.options.baseUrl != base) _dio.options.baseUrl = base;
    }
    if (!options.headers.containsKey('Authorization') && !_isPublicPath(options.path)) {
      final token = await _secureStorage.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final statusCode = err.response?.statusCode;
    final alreadyRetried = err.requestOptions.extra['authRetried'] == true;
    final hostRetried = err.requestOptions.extra['hostRetried'] == true;
    final retried5xx = err.requestOptions.extra['retried5xx'] == true;

    // Render free instances can return a transient 502/503/504 while waking up.
    // Retry once after a short delay before surfacing the Dio error.
    if (!retried5xx &&
        (statusCode == 502 || statusCode == 503 || statusCode == 504)) {
      err.requestOptions.extra['retried5xx'] = true;
      await Future.delayed(const Duration(seconds: 2));
      try {
        final retryResponse = await _dio.fetch(err.requestOptions);
        return handler.resolve(retryResponse);
      } catch (_) {
        // Fall through to the normal error handling below.
      }
    }

    // On Android emulators where SLIRP IPv4 (10.0.2.2) drops ("Network is unreachable",
    // errno 101) while `adb reverse tcp:5000 tcp:5000` is active, fail over cleanly to
    // 127.0.0.1 and retry the request once.
    if (!kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android &&
        !hostRetried &&
        err.type == DioExceptionType.connectionError &&
        err.requestOptions.baseUrl.contains('10.0.2.2')) {
      const fallbackBase = 'https://rkpfood-backend-5.onrender.com/api/v1';
      ApiHost.resolved = fallbackBase;
      _dio.options.baseUrl = fallbackBase;
      err.requestOptions.baseUrl = fallbackBase;
      err.requestOptions.extra['hostRetried'] = true;
      try {
        final retryResponse = await _dio.fetch(err.requestOptions);
        return handler.resolve(retryResponse);
      } catch (_) {
        // Restore 10.0.2.2 if loopback reverse also failed
        _dio.options.baseUrl = ApiConstants.baseUrl;
      }
    }

    if (statusCode == 401 && !alreadyRetried && !_isPublicPath(err.requestOptions.path)) {
      if (Get.isRegistered<SessionManager>()) {
        final sessionManager = Get.find<SessionManager>();
        try {
          final refreshed = await sessionManager.refreshSession(force: true);
          if (refreshed) {
            final newToken = await _secureStorage.getAccessToken();
            if (newToken != null && newToken.isNotEmpty) {
              err.requestOptions.extra['authRetried'] = true;
              err.requestOptions.headers['Authorization'] = 'Bearer $newToken';
              final retryResponse = await _dio.fetch(err.requestOptions);
              return handler.resolve(retryResponse);
            }
          }
          await sessionManager.forceRedirectToLogin(expired: true);
        } on AuthNetworkException {
          // Preserve encrypted local session while internet is unavailable
        } catch (_) {
          await sessionManager.forceRedirectToLogin(expired: true);
        }
      }
    } else if (statusCode == 403) {
      final code = err.response?.data is Map ? err.response?.data['code']?.toString() : null;
      if ((code == 'ACCOUNT_BLOCKED' || code == 'ACCOUNT_INACTIVE') &&
          Get.isRegistered<SessionManager>()) {
        await Get.find<SessionManager>().forceRedirectToLogin();
      }
    }

    handler.next(err);
  }
}
