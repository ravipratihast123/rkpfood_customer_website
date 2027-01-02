import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../data/models/user_model.dart';
import '../../routes/app_routes.dart';
import '../../routes/auth_guard_middleware.dart';
import '../../services/auth_service.dart';
import '../../services/session_manager.dart';

/// Permanent GetX AuthController coordinating UI authentication state,
/// startup session restoration, multi-role navigation, and explicit logout.
class AuthController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();
  final SessionManager _session = Get.find<SessionManager>();

  String _pendingWebRoute = '';

  Rx<SessionStatus> get sessionStatus => _session.status;
  RxBool get isServerVerified => _session.isServerVerified;
  RxBool get isOfflineSession => _session.isOfflineSession;
  Rx<UserModel?> get currentUser => _authService.currentUser;
  RxString get userRole => _session.userRole;
  RxList<String> get permissions => _session.permissions;
  RxString get firebasePhotoUrl => _authService.firebasePhotoUrl;

  bool get isLoggedIn => _session.hasActiveSession;

  bool get canAccessWebsite {
    if (!kIsWeb) return _session.hasActiveSession;
    if (_session.status.value != SessionStatus.authenticated) return false;
    if (!_session.isServerVerified.value) return false;
    final user = _authService.currentUser.value ?? _session.currentUser.value;
    if (user == null || user.isBlocked || !user.isActive) return false;
    final role = (user.role ?? _session.userRole.value).toLowerCase();
    return role.isEmpty || role == 'customer';
  }

  bool get isChecking => _session.status.value == SessionStatus.unknown;
  bool get isSessionExpired => _session.status.value == SessionStatus.sessionExpired;
  bool get isLoggingOut => _session.status.value == SessionStatus.loggingOut;

  Future<SessionStatus> restoreSession() => _session.restoreSession();

  Future<bool> ensureServerVerified() => _session.ensureServerVerified();

  String get dashboardRoute =>
      kIsWeb ? AppRoutes.webHome : _session.dashboardRouteForRole(userRole.value);

  Future<SessionStatus> bootstrapWebSession() async {
    var status = _session.status.value;
    if (status == SessionStatus.unknown || !_session.hasActiveSession) {
      status = await _session.restoreSession();
    }

    if (status == SessionStatus.authenticated) {
      final user = _authService.currentUser.value ?? _session.currentUser.value;
      if (user == null || user.isBlocked || !user.isActive) {
        await _session.clearLocalSession();
        return SessionStatus.unauthenticated;
      }
      final role = (user.role ?? _session.userRole.value).toLowerCase();
      if (!(role.isEmpty || role == 'customer')) {
        await _session.clearLocalSession();
        return SessionStatus.unauthenticated;
      }
      _authService.currentUser.value = user;
      return status;
    }
    return status;
  }

  Future<String> resolveWebInitialRoute() async {
    final status = await bootstrapWebSession();
    if (status == SessionStatus.authenticated && canAccessWebsite) {
      final initial = AuthGuardMiddleware.initialLocation;
      final path = Uri.parse(initial).path;
      if (initial.isEmpty || path == AppRoutes.webHome) {
        return AppRoutes.webHome;
      }
      if (AuthGuardMiddleware.isPublicPath(path) ||
          AuthGuardMiddleware.isAuthScreen(path) ||
          path == AppRoutes.webAuthCheck) {
        return dashboardRoute;
      }
      return initial;
    }

    final initial = AuthGuardMiddleware.initialLocation;
    final path = Uri.parse(initial).path;
    if (!AuthGuardMiddleware.isPublicPath(path) &&
        !AuthGuardMiddleware.isAuthScreen(path) &&
        path != AppRoutes.webHome) {
      stashNextRoute(initial);
    }
    return AppRoutes.login;
  }

  void stashNextRoute(String route) {
    if (route.trim().isEmpty) return;
    final path = Uri.parse(route).path;
    if (AuthGuardMiddleware.isPublicPath(path) ||
        AuthGuardMiddleware.isAuthScreen(path)) {
      return;
    }
    _pendingWebRoute = route;
  }

  String consumePostLoginRoute() {
    final route = _pendingWebRoute;
    _pendingWebRoute = '';
    if (route.trim().isEmpty) return dashboardRoute;
    final path = Uri.parse(route).path;
    if (AuthGuardMiddleware.isPublicPath(path) ||
        AuthGuardMiddleware.isAuthScreen(path) ||
        path == AppRoutes.webAuthCheck) {
      return dashboardRoute;
    }
    return route;
  }

  void clearPendingRoute() => _pendingWebRoute = '';

  Future<Map<String, dynamic>> loginWithEmail({
    required String email,
    required String password,
  }) {
    return _authService.loginWithEmail(email: email, password: password);
  }

  Future<Map<String, dynamic>> registerWithEmail({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) {
    return _authService.registerWithEmail(
      name: name,
      email: email,
      password: password,
      phone: phone,
    );
  }

  Future<Map<String, dynamic>> signInWithGoogle() =>
      _authService.signInWithGoogle();

  Future<Map<String, dynamic>?> completePendingGoogleRedirect() =>
      _authService.completePendingGoogleRedirect();

  Future<Map<String, dynamic>> forgotPassword(String email) =>
      _authService.forgotPassword(email);

  Future<void> logout({bool allDevices = false}) async {
    clearPendingRoute();
    await _authService.logout(allDevices: allDevices);
  }
}
