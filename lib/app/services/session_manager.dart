import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../core/constants/app_constants.dart';
import '../data/models/user_model.dart';
import '../data/repositories/auth_repository.dart';
import '../routes/app_routes.dart';
import 'connectivity_service.dart';
import 'secure_storage_service.dart';
import 'storage_service.dart';

enum SessionStatus {
  unknown,
  authenticated,
  offlineCached,
  unauthenticated,
  sessionExpired,
  loggingOut,
}

class JwtTokenParser {
  static Map<String, dynamic>? decodePayload(String? token) {
    if (token == null || token.isEmpty) return null;
    final parts = token.split('.');
    if (parts.length != 3) return null;
    try {
      final normalized = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final map = jsonDecode(decoded);
      if (map is Map) return Map<String, dynamic>.from(map);
    } catch (_) {}
    return null;
  }

  static DateTime? getExpiration(String? token) {
    final payload = decodePayload(token);
    if (payload == null) return null;
    final exp = payload['exp'];
    if (exp is num) {
      return DateTime.fromMillisecondsSinceEpoch(exp.toInt() * 1000, isUtc: true);
    }
    return null;
  }

  static bool isExpired(String? token, {Duration buffer = Duration.zero}) {
    if (token == null || token.isEmpty) return true;
    final exp = getExpiration(token);
    if (exp == null) return true;
    return DateTime.now().toUtc().add(buffer).isAfter(exp);
  }
}

class SessionManager extends GetxService with WidgetsBindingObserver {
  final SecureStorageService _secureStorage = Get.find<SecureStorageService>();
  final StorageService _storage = Get.find<StorageService>();
  final AuthRepository _authRepo = Get.find<AuthRepository>();

  final Rx<SessionStatus> status = SessionStatus.unknown.obs;
  final RxBool isServerVerified = false.obs;
  final RxBool isOfflineSession = false.obs;
  final Rx<UserModel?> currentUser = Rx<UserModel?>(null);
  final RxString userRole = ''.obs;
  final RxList<String> permissions = <String>[].obs;
  final RxnString sessionId = RxnString();

  final List<FutureOr<void> Function()> _socketDisconnectHooks = [];
  Completer<bool>? _refreshInFlight;
  Completer<SessionStatus>? _restoreInFlight;
  bool _isHandlingForcedLogout = false;
  Worker? _connectivityWorker;

  bool get hasActiveSession =>
      status.value == SessionStatus.authenticated ||
      status.value == SessionStatus.offlineCached;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _observeConnectivity();
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivityWorker?.dispose();
    super.onClose();
  }

  void _observeConnectivity() {
    if (Get.isRegistered<ConnectivityService>()) {
      final connectivity = Get.find<ConnectivityService>();
      _connectivityWorker = ever<bool>(connectivity.isConnected, (connected) {
        if (connected && hasActiveSession && !isServerVerified.value) {
          revalidateIfNeeded();
        }
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && hasActiveSession) {
      revalidateIfNeeded();
    }
  }

  void registerSocketDisconnectHook(FutureOr<void> Function() hook) {
    if (!_socketDisconnectHooks.contains(hook)) {
      _socketDisconnectHooks.add(hook);
    }
  }

  Future<void> disconnectSockets() async {
    for (final hook in List<FutureOr<void> Function()>.from(_socketDisconnectHooks)) {
      try {
        await hook();
      } catch (e) {
        debugPrint('Socket disconnect hook note: $e');
      }
    }
  }

  String _deviceDescription() {
    if (kIsWeb) return 'flutter-web';
    return 'flutter-${defaultTargetPlatform.name}';
  }

  /// Resolves the initial dashboard route for the backend-verified role.
  String dashboardRouteForRole(String? role) {
    switch (role) {
      case 'customer':
      case 'seller':
      case 'admin':
      case 'super_admin':
      case 'support':
      case 'finance':
      case 'operations':
        return AppRoutes.main;
      default:
        return AppRoutes.main;
    }
  }

  Future<void> persistAuthenticatedSession({
    required String accessToken,
    String? refreshToken,
    String? sid,
    required UserModel user,
    List<String>? userPermissions,
  }) async {
    await _secureStorage.setAccessToken(accessToken);
    if (refreshToken != null && refreshToken.isNotEmpty) {
      await _secureStorage.setRefreshToken(refreshToken);
    }
    final resolvedSid =
        sid ?? JwtTokenParser.decodePayload(accessToken)?['sid']?.toString();
    if (resolvedSid != null && resolvedSid.isNotEmpty) {
      await _secureStorage.setSessionId(resolvedSid);
      sessionId.value = resolvedSid;
    }

    final expiresAt = JwtTokenParser.getExpiration(accessToken);
    final refreshExpiresAt = JwtTokenParser.getExpiration(refreshToken);

    await _secureStorage.setSessionMetadata({
      'userId': user.id,
      'role': user.role ?? 'customer',
      'permissions': userPermissions ?? permissions.toList(),
      'expiresAt': expiresAt?.toIso8601String(),
      'refreshExpiresAt': refreshExpiresAt?.toIso8601String(),
      'lastVerifiedAt': DateTime.now().toUtc().toIso8601String(),
    });

    _storage.userData = user.toJson();
    _storage.isOnboardingComplete = true;

    currentUser.value = user;
    userRole.value = user.role ?? 'customer';
    if (userPermissions != null) {
      permissions.assignAll(userPermissions);
    }
    isServerVerified.value = true;
    isOfflineSession.value = false;
    status.value = SessionStatus.authenticated;
  }

  /// Restores and validates an existing session on app startup.
  /// Never trusts cached local roles without backend verification when online.
  Future<SessionStatus> restoreSession() async {
    final inFlight = _restoreInFlight;
    if (inFlight != null) return inFlight.future;
    final completer = Completer<SessionStatus>();
    _restoreInFlight = completer;
    try {
      final result = await _restoreSessionInternal();
      if (!completer.isCompleted) completer.complete(result);
      return result;
    } catch (error, stackTrace) {
      if (!completer.isCompleted) completer.completeError(error, stackTrace);
      rethrow;
    } finally {
      _restoreInFlight = null;
    }
  }

  Future<SessionStatus> _restoreSessionInternal() async {
    final accessToken = await _secureStorage.getAccessToken();
    final refreshToken = await _secureStorage.getRefreshToken();
    sessionId.value = await _secureStorage.getSessionId();
    final hadSavedSession = (accessToken != null && accessToken.isNotEmpty) ||
        (refreshToken != null && refreshToken.isNotEmpty);

    if ((accessToken == null || accessToken.isEmpty) &&
        (refreshToken == null || refreshToken.isEmpty)) {
      await clearLocalSession();
      return SessionStatus.unauthenticated;
    }

    // 1. Access token present and not expired locally -> validate online via /auth/me
    if (accessToken != null &&
        accessToken.isNotEmpty &&
        !JwtTokenParser.isExpired(accessToken, buffer: const Duration(seconds: 30))) {
      try {
        final meRes = await _authRepo.fetchMe(accessToken: accessToken);
        if (meRes['success'] == true && meRes['data'] != null) {
          final data = meRes['data'] as Map<String, dynamic>;
          final userJson = data['user'] is Map
              ? Map<String, dynamic>.from(data['user'] as Map)
              : data;
          final user = UserModel.fromJson(userJson);
          final perms = (data['permissions'] as List?)
                  ?.map((e) => e.toString())
                  .toList() ??
              const <String>[];
          await persistAuthenticatedSession(
            accessToken: accessToken,
            refreshToken: refreshToken,
            sid: data['session'] is Map ? data['session']['sessionId']?.toString() : null,
            user: user,
            userPermissions: perms,
          );
          return SessionStatus.authenticated;
        }
      } on AuthRejectedException catch (e) {
        if (e.statusCode == 403) {
          await clearLocalSession();
          return SessionStatus.unauthenticated;
        }
        // 401 -> fall through to refresh token flow
      } on AuthNetworkException {
        return _enterOfflineCachedMode(
          accessToken: accessToken,
          refreshToken: refreshToken,
        );
      } catch (_) {
        return _enterOfflineCachedMode(
          accessToken: accessToken,
          refreshToken: refreshToken,
        );
      }
    }

    // 2. Access token missing, expired, or rejected with 401 -> refresh via backend
    if (refreshToken != null && refreshToken.isNotEmpty) {
      try {
        final refreshed = await refreshSession(force: true);
        if (refreshed) {
          return SessionStatus.authenticated;
        }
        final expiredStatus = hadSavedSession
            ? SessionStatus.sessionExpired
            : SessionStatus.unauthenticated;
        await clearLocalSession(nextStatus: expiredStatus);
        return expiredStatus;
      } on AuthNetworkException {
        return _enterOfflineCachedMode(
          accessToken: accessToken,
          refreshToken: refreshToken,
        );
      }
    }

    await clearLocalSession(
      nextStatus: hadSavedSession
          ? SessionStatus.sessionExpired
          : SessionStatus.unauthenticated,
    );
    return hadSavedSession
        ? SessionStatus.sessionExpired
        : SessionStatus.unauthenticated;
  }

  Future<SessionStatus> _enterOfflineCachedMode({
    String? accessToken,
    String? refreshToken,
  }) async {
    final cachedJson = _storage.userData;
    final bool refreshStillValid = refreshToken != null &&
        refreshToken.isNotEmpty &&
        !JwtTokenParser.isExpired(refreshToken);
    final bool accessStillValid = accessToken != null &&
        accessToken.isNotEmpty &&
        !JwtTokenParser.isExpired(accessToken);

    if (cachedJson != null && (accessStillValid || refreshStillValid)) {
      final cachedUser = UserModel.fromJson(cachedJson);
      final meta = await _secureStorage.getSessionMetadata();
      final metaPerms = (meta?['permissions'] as List?)
              ?.map((e) => e.toString())
              .toList() ??
          const <String>[];

      currentUser.value = cachedUser;
      userRole.value = cachedUser.role ?? 'customer';
      permissions.assignAll(metaPerms);
      isServerVerified.value = false;
      isOfflineSession.value = true;
      status.value = SessionStatus.offlineCached;
      return SessionStatus.offlineCached;
    }

    await clearLocalSession();
    return SessionStatus.unauthenticated;
  }

  /// Synchronized refresh mutex so concurrent 401 calls share a single rotation.
  /// Throws AuthNetworkException when offline so callers can preserve local tokens.
  Future<bool> refreshSession({bool force = false}) async {
    if (_refreshInFlight != null) {
      return _refreshInFlight!.future;
    }

    final completer = Completer<bool>();
    _refreshInFlight = completer;

    try {
      final currentAccess = await _secureStorage.getAccessToken();
      if (!force &&
          currentAccess != null &&
          !JwtTokenParser.isExpired(currentAccess, buffer: AppConstants.refreshTokenBuffer)) {
        completer.complete(true);
        return true;
      }

      final refreshToken = await _secureStorage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        completer.complete(false);
        return false;
      }

      final res = await _authRepo.refreshSessionToken(
        refreshToken: refreshToken,
        deviceInfo: _deviceDescription(),
      );

      if (res['success'] == true && res['data'] != null) {
        final data = Map<String, dynamic>.from(res['data'] as Map);
        final newToken = data['token']?.toString();
        final newRefresh = data['refreshToken']?.toString();
        final newSid = data['sessionId']?.toString();
        final userMap = data['user'] is Map
            ? Map<String, dynamic>.from(data['user'] as Map)
            : _storage.userData;

        if (newToken == null || newToken.isEmpty) {
          completer.complete(false);
          return false;
        }

        if (userMap != null) {
          final user = UserModel.fromJson(userMap);
          final perms = (data['permissions'] as List?)
                  ?.map((e) => e.toString())
                  .toList() ??
              permissions.toList();
          await persistAuthenticatedSession(
            accessToken: newToken,
            refreshToken: newRefresh ?? refreshToken,
            sid: newSid,
            user: user,
            userPermissions: perms,
          );
        } else {
          await _secureStorage.setAccessToken(newToken);
          if (newRefresh != null) await _secureStorage.setRefreshToken(newRefresh);
          if (newSid != null) await _secureStorage.setSessionId(newSid);
          isServerVerified.value = true;
          isOfflineSession.value = false;
          status.value = SessionStatus.authenticated;
        }

        completer.complete(true);
        return true;
      }

      completer.complete(false);
      return false;
    } on AuthRejectedException {
      await clearLocalSession(nextStatus: SessionStatus.sessionExpired);
      completer.complete(false);
      return false;
    } on AuthNetworkException {
      completer.complete(false);
      rethrow;
    } catch (e) {
      debugPrint('Refresh session error: $e');
      completer.complete(false);
      return false;
    } finally {
      _refreshInFlight = null;
    }
  }

  /// Ensures the session has been verified with the backend before protected operations.
  Future<bool> ensureServerVerified() async {
    if (isServerVerified.value) return true;
    final restored = await restoreSession();
    return restored == SessionStatus.authenticated;
  }

  Future<void> revalidateIfNeeded() async {
    final accessToken = await _secureStorage.getAccessToken();
    if (accessToken == null || accessToken.isEmpty) return;

    if (!isServerVerified.value ||
        JwtTokenParser.isExpired(accessToken, buffer: AppConstants.refreshTokenBuffer)) {
      final result = await restoreSession();
      if (result == SessionStatus.unauthenticated) {
        await forceRedirectToLogin();
      }
    }
  }

  /// Marks a logout as in progress so protected screens close immediately.
  void markLoggingOut() {
    status.value = SessionStatus.loggingOut;
  }

  Future<void> clearLocalSession({
    SessionStatus nextStatus = SessionStatus.unauthenticated,
  }) async {
    await disconnectSockets();
    await _secureStorage.clearSession();
    _storage.userData = null;
    currentUser.value = null;
    userRole.value = '';
    permissions.clear();
    sessionId.value = null;
    isServerVerified.value = false;
    isOfflineSession.value = false;
    status.value = nextStatus;
  }

  Future<void> forceRedirectToLogin({bool expired = false}) async {
    if (_isHandlingForcedLogout) return;
    _isHandlingForcedLogout = true;
    try {
      await clearLocalSession(
        nextStatus: expired
            ? SessionStatus.sessionExpired
            : SessionStatus.unauthenticated,
      );
      if (Get.currentRoute != AppRoutes.login) {
        Get.offAllNamed(AppRoutes.login);
      }
    } finally {
      Future.delayed(const Duration(milliseconds: 500), () {
        _isHandlingForcedLogout = false;
      });
    }
  }
}
