import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb;
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:get/get.dart';
import '../core/constants/api_constants.dart';
import '../data/models/user_model.dart';
import '../data/repositories/auth_repository.dart';
import '../routes/app_routes.dart';
import 'api_client.dart';
import 'secure_storage_service.dart';
import 'session_manager.dart';
import 'storage_service.dart';

class AuthService extends GetxService {
  fb.FirebaseAuth? get _firebaseAuth {
    try {
      return fb.FirebaseAuth.instance;
    } catch (_) {
      return null;
    }
  }

  static const String _webGoogleClientId =
      String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
  GoogleSignIn? _googleSignInClient;

  GoogleSignIn? _getGoogleSignIn() {
    if (_googleSignInClient != null) return _googleSignInClient;
    if (kIsWeb) {
      if (_webGoogleClientId.isEmpty) return null;
      _googleSignInClient = GoogleSignIn(clientId: _webGoogleClientId);
    } else {
      _googleSignInClient = GoogleSignIn();
    }
    return _googleSignInClient;
  }

  final ApiClient _api = Get.find<ApiClient>();
  final StorageService _storage = Get.find<StorageService>();
  final SecureStorageService _secureStorage = Get.find<SecureStorageService>();
  final AuthRepository _authRepo = Get.find<AuthRepository>();
  final SessionManager _session = Get.find<SessionManager>();

  final Rx<UserModel?> currentUser = Rx<UserModel?>(null);
  bool get isLoggedIn => currentUser.value != null || _session.hasActiveSession;
  bool get isServerVerified => _session.isServerVerified.value;
  bool get isOfflineSession => _session.isOfflineSession.value;
  List<String> get permissions => _session.permissions;

  @override
  void onInit() {
    super.onInit();
    ever<UserModel?>(_session.currentUser, (user) {
      currentUser.value = user;
    });
    _loadSavedUser();
  }

  void _loadSavedUser() {
    final data = _storage.userData;
    if (data != null) {
      currentUser.value = UserModel.fromJson(data);
    }
  }

  String _deviceDescription() {
    if (kIsWeb) return 'flutter-web';
    return 'flutter-${defaultTargetPlatform.name}';
  }

  Future<Map<String, dynamic>> registerWithEmail({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    try {
      String? idToken;
      try {
        if (_firebaseAuth != null) {
          final credential = await _firebaseAuth!.createUserWithEmailAndPassword(
            email: email,
            password: password,
          );
          await credential.user?.updateDisplayName(name);
          try {
            await credential.user?.sendEmailVerification();
          } catch (_) {}
          idToken = await credential.user?.getIdToken();
        }
      } catch (_) {}

      final Map<String, dynamic> payload = {
        'name': name,
        'email': email,
        'password': password,
        'deviceInfo': _deviceDescription(),
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (_storage.fcmToken != null && _storage.fcmToken!.isNotEmpty)
          'fcmToken': _storage.fcmToken,
        if (idToken != null && idToken.isNotEmpty) 'firebaseToken': idToken,
      };

      final data = await _authRepo.register(payload);

      if (data['success'] == true && data['data'] != null) {
        final resData = Map<String, dynamic>.from(data['data'] as Map);
        final token = resData['token']?.toString() ?? '';
        final refreshToken = resData['refreshToken']?.toString();
        final sid = resData['sessionId']?.toString();
        final user = UserModel.fromJson(
          Map<String, dynamic>.from(resData['user'] as Map),
        );
        final perms = (resData['permissions'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const <String>[];

        await _session.persistAuthenticatedSession(
          accessToken: token,
          refreshToken: refreshToken,
          sid: sid,
          user: user,
          userPermissions: perms,
        );
        currentUser.value = user;

        return {'success': true, 'user': user, 'permissions': perms};
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Registration failed',
      };
    } on fb.FirebaseAuthException catch (e) {
      return {'success': false, 'message': _getFirebaseErrorMessage(e.code)};
    } on DioException catch (e) {
      return {
        'success': false,
        'message': _authRepo.extractErrorMessage(e, fallback: 'Registration failed'),
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> loginWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      String? idToken;
      try {
        if (_firebaseAuth != null) {
          final credential = await _firebaseAuth!.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
          idToken = await credential.user?.getIdToken();
        }
      } catch (_) {}

      final Map<String, dynamic> data = (idToken != null && idToken.isNotEmpty)
          ? await _authRepo.loginWithFirebase(
              firebaseToken: idToken,
              fcmToken: _storage.fcmToken,
              deviceInfo: _deviceDescription(),
            )
          : await _authRepo.loginWithEmail(
              email: email,
              password: password,
              fcmToken: _storage.fcmToken,
              deviceInfo: _deviceDescription(),
            );

      if (data['success'] == true && data['data'] != null) {
        final resData = Map<String, dynamic>.from(data['data'] as Map);
        final token = resData['token']?.toString() ?? '';
        final refreshToken = resData['refreshToken']?.toString();
        final sid = resData['sessionId']?.toString();
        final user = UserModel.fromJson(
          Map<String, dynamic>.from(resData['user'] as Map),
        );
        final perms = (resData['permissions'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const <String>[];

        await _session.persistAuthenticatedSession(
          accessToken: token,
          refreshToken: refreshToken,
          sid: sid,
          user: user,
          userPermissions: perms,
        );
        currentUser.value = user;

        return {'success': true, 'user': user, 'permissions': perms};
      }

      return {'success': false, 'message': data['message'] ?? 'Login failed'};
    } on fb.FirebaseAuthException catch (e) {
      return {'success': false, 'message': _getFirebaseErrorMessage(e.code)};
    } on DioException catch (e) {
      return {
        'success': false,
        'message': _authRepo.extractErrorMessage(e, fallback: 'Login failed'),
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> signInWithGoogle() async {
    try {
      final googleSignIn = _getGoogleSignIn();
      if (googleSignIn == null) {
        return {
          'success': false,
          'message':
              'Google sign-in is not configured for web. Please use email login.',
        };
      }
      final googleUser = await googleSignIn.signIn();
      if (googleUser == null) {
        return {'success': false, 'message': 'Google sign-in cancelled'};
      }

      final googleAuth = await googleUser.authentication;
      final credential = fb.GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      if (_firebaseAuth == null) {
        return {
          'success': false,
          'message': 'Firebase authentication is uninitialized',
        };
      }
      final userCredential =
          await _firebaseAuth!.signInWithCredential(credential);
      final idToken = await userCredential.user?.getIdToken();
      if (idToken == null || idToken.isEmpty) {
        return {
          'success': false,
          'message': 'Could not obtain Firebase ID token',
        };
      }

      final data = await _authRepo.loginWithFirebase(
        firebaseToken: idToken,
        fcmToken: _storage.fcmToken,
        deviceInfo: _deviceDescription(),
      );

      if (data['success'] == true && data['data'] != null) {
        final resData = Map<String, dynamic>.from(data['data'] as Map);
        final token = resData['token']?.toString() ?? '';
        final refreshToken = resData['refreshToken']?.toString();
        final sid = resData['sessionId']?.toString();
        final user = UserModel.fromJson(
          Map<String, dynamic>.from(resData['user'] as Map),
        );
        final perms = (resData['permissions'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            const <String>[];

        await _session.persistAuthenticatedSession(
          accessToken: token,
          refreshToken: refreshToken,
          sid: sid,
          user: user,
          userPermissions: perms,
        );
        currentUser.value = user;

        return {'success': true, 'user': user, 'permissions': perms};
      }

      return {
        'success': false,
        'message': data['message'] ?? 'Google login failed',
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'message': _authRepo.extractErrorMessage(e, fallback: 'Google login failed'),
      };
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> forgotPassword(String email) async {
    if (_firebaseAuth != null) {
      try {
        await _firebaseAuth!.sendPasswordResetEmail(email: email);
      } catch (_) {}
    }

    try {
      final response = await _api.post(
        ApiConstants.forgotPassword,
        data: {'email': email},
      );
      if (response.data['success'] == true) {
        return {
          'success': true,
          'message': response.data['message'] ?? 'Password reset email sent',
        };
      }
      return {
        'success': false,
        'message': response.data['message'] ?? 'Failed to send reset email',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Could not send reset email. Please try again.',
      };
    }
  }

  Future<Map<String, dynamic>> sendPasswordResetOtp(String email) async {
    try {
      final response = await _api.post(
        ApiConstants.forgotPasswordSendOtp,
        data: {'email': email},
      );
      if (response.data['success'] == true) {
        return {
          'success': true,
          'message': response.data['message'] ?? 'OTP sent to your email',
          'data': response.data['data'],
        };
      }
      return {
        'success': false,
        'message': response.data['message'] ?? 'Failed to send OTP',
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'message': _authRepo.extractErrorMessage(e, fallback: 'Failed to send OTP'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Could not send OTP. Please try again.'};
    }
  }

  Future<Map<String, dynamic>> verifyPasswordResetOtp(
      String email, String otp) async {
    try {
      final response = await _api.post(
        ApiConstants.forgotPasswordVerifyOtp,
        data: {'email': email, 'otp': otp},
      );
      if (response.data['success'] == true) {
        final data = response.data['data'] is Map
            ? Map<String, dynamic>.from(response.data['data'] as Map)
            : <String, dynamic>{};
        return {
          'success': true,
          'message': response.data['message'] ?? 'OTP verified',
          'resetToken': data['resetToken']?.toString() ?? '',
        };
      }
      return {
        'success': false,
        'message': response.data['message'] ?? 'Invalid OTP',
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'message': _authRepo.extractErrorMessage(e, fallback: 'Invalid OTP'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Could not verify OTP. Please try again.'};
    }
  }

  Future<Map<String, dynamic>> resetPasswordWithOtp(
      String email, String resetToken, String newPassword) async {
    try {
      final response = await _api.post(
        ApiConstants.forgotPasswordReset,
        data: {
          'email': email,
          'resetToken': resetToken,
          'newPassword': newPassword,
        },
      );
      if (response.data['success'] == true) {
        return {
          'success': true,
          'message': response.data['message'] ?? 'Password reset successful',
        };
      }
      return {
        'success': false,
        'message': response.data['message'] ?? 'Failed to reset password',
      };
    } on DioException catch (e) {
      return {
        'success': false,
        'message': _authRepo.extractErrorMessage(e, fallback: 'Failed to reset password'),
      };
    } catch (e) {
      return {'success': false, 'message': 'Could not reset password. Please try again.'};
    }
  }

  Future<void> logout({bool allDevices = false}) async {
    final accessToken = await _secureStorage.getAccessToken();
    final refreshToken = await _secureStorage.getRefreshToken();
    final sid = await _secureStorage.getSessionId();
    final fcmToken = _storage.fcmToken;

    try {
      if (accessToken != null && accessToken.isNotEmpty) {
        await _authRepo.logout(
          accessToken: accessToken,
          refreshToken: refreshToken,
          sessionId: sid,
          fcmToken: fcmToken,
          allDevices: allDevices,
        );
      }
    } catch (_) {
      // Best-effort server revocation if offline or already expired
    }

    try {
      await _firebaseAuth?.signOut().timeout(const Duration(seconds: 2));
    } catch (_) {}
    try {
      await _googleSignInClient?.signOut().timeout(const Duration(seconds: 2));
    } catch (_) {}

    await _session.clearLocalSession();
    currentUser.value = null;

    if (Get.currentRoute != AppRoutes.login) {
      Get.offAllNamed(AppRoutes.login);
    }
  }

  Future<UserModel?> fetchProfile() async {
    try {
      final res = await _authRepo.fetchMe();
      if (res['success'] == true && res['data'] != null) {
        final data = Map<String, dynamic>.from(res['data'] as Map);
        final userJson = data['user'] is Map
            ? Map<String, dynamic>.from(data['user'] as Map)
            : data;
        final user = UserModel.fromJson(userJson);
        final perms = (data['permissions'] as List?)
                ?.map((e) => e.toString())
                .toList() ??
            _session.permissions.toList();
        final token = await _secureStorage.getAccessToken();
        final refresh = await _secureStorage.getRefreshToken();
        if (token != null) {
          await _session.persistAuthenticatedSession(
            accessToken: token,
            refreshToken: refresh,
            user: user,
            userPermissions: perms,
          );
        } else {
          _storage.userData = user.toJson();
          currentUser.value = user;
        }
        return user;
      }
    } catch (_) {}
    return null;
  }

  Future<void> updateFcmToken(String token) async {
    try {
      await _authRepo.updateFcmToken(token);
    } catch (_) {}
  }

  String _getFirebaseErrorMessage(String code) {
    switch (code) {
      case 'user-not-found':
        return 'No account found with this email';
      case 'wrong-password':
        return 'Incorrect password';
      case 'email-already-in-use':
        return 'Email is already registered';
      case 'weak-password':
        return 'Password is too weak';
      case 'invalid-email':
        return 'Invalid email address';
      case 'user-disabled':
        return 'This account has been disabled';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later';
      case 'network-request-failed':
        return 'Network error. Please check your connection';
      default:
        return 'Authentication error occurred';
    }
  }
}
