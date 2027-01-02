import 'package:get/get.dart';
import '../../data/models/user_model.dart';
import '../../services/auth_service.dart';
import '../../services/session_manager.dart';

/// Permanent GetX AuthController coordinating UI authentication state,
/// startup session restoration, multi-role navigation, and explicit logout.
class AuthController extends GetxController {
  final AuthService _authService = Get.find<AuthService>();
  final SessionManager _session = Get.find<SessionManager>();

  Rx<SessionStatus> get sessionStatus => _session.status;
  RxBool get isServerVerified => _session.isServerVerified;
  RxBool get isOfflineSession => _session.isOfflineSession;
  Rx<UserModel?> get currentUser => _authService.currentUser;
  RxString get userRole => _session.userRole;
  RxList<String> get permissions => _session.permissions;

  bool get isLoggedIn => _session.hasActiveSession;

  Future<SessionStatus> restoreSession() => _session.restoreSession();

  Future<bool> ensureServerVerified() => _session.ensureServerVerified();

  String get dashboardRoute => _session.dashboardRouteForRole(userRole.value);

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

  Future<void> logout({bool allDevices = false}) =>
      _authService.logout(allDevices: allDevices);
}
