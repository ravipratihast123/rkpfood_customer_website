import 'dart:async';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../../routes/app_routes.dart';
import '../../services/session_manager.dart';
import '../../services/storage_service.dart';
import '../auth/auth_controller.dart';

class SplashController extends GetxController {
  final AuthController _authController = Get.find<AuthController>();
  final SessionManager _session = Get.find<SessionManager>();
  final StorageService _storage = Get.find<StorageService>();

  bool _hasNavigated = false;
  bool _navigationDone = false;
  Timer? _watchdog;

  @override
  void onInit() {
    super.onInit();
    // Hard safety net: never keep the user on splash if something hangs.
    _watchdog = Timer(const Duration(seconds: 12), () {
      if (!_navigationDone) _safeNavigate(AppRoutes.login);
    });
    _startNavigationSequence();
  }

  @override
  void onClose() {
    _watchdog?.cancel();
    super.onClose();
  }

  Future<void> _startNavigationSequence() async {
    try {
      // Run session validation alongside brief brand display so valid users skip login without lag
      final results = await Future.wait<dynamic>([
        _authController
            .restoreSession()
            .timeout(const Duration(seconds: 8), onTimeout: () {
          return _session.hasActiveSession
              ? _session.status.value
              : SessionStatus.unauthenticated;
        }),
        Future.delayed(const Duration(milliseconds: 800)),
      ]);

      if (_hasNavigated) return;

      final SessionStatus status = results[0] as SessionStatus;
      if (status == SessionStatus.authenticated ||
          status == SessionStatus.offlineCached) {
        _safeNavigate(_authController.dashboardRoute);
        return;
      }

      if (!_storage.isOnboardingComplete) {
        _safeNavigate(AppRoutes.onboarding);
        return;
      }

      _safeNavigate(AppRoutes.login);
    } catch (e) {
      debugPrint('Splash navigation fallback due to error: $e');
      _safeNavigate(AppRoutes.login);
    }
  }

  void _safeNavigate(String route) {
    if (_hasNavigated) return;
    _hasNavigated = true;

    void go() {
      if (_navigationDone) return;
      _navigationDone = true;
      _watchdog?.cancel();
      if (Get.currentRoute != route) {
        Get.offAllNamed(route);
      }
    }

    // Navigate after the current frame when possible. Also schedule a frame
    // and keep a timer fallback, because if the splash animation is static
    // (reduced motion or failed asset load) no frame may be scheduled and a
    // post-frame callback alone can leave the app stuck on splash forever.
    WidgetsBinding.instance.addPostFrameCallback((_) => go());
    WidgetsBinding.instance.scheduleFrame();
    Future.delayed(const Duration(milliseconds: 100), go);
  }
}
