import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';

import 'package:client_app/app/data/repositories/auth_repository.dart';
import 'package:client_app/app/modules/auth/auth_controller.dart';
import 'package:client_app/app/modules/splash/splash_controller.dart';
import 'package:client_app/app/routes/app_routes.dart';
import 'package:client_app/app/services/api_client.dart';
import 'package:client_app/app/services/auth_service.dart';
import 'package:client_app/app/services/secure_storage_service.dart';
import 'package:client_app/app/services/session_manager.dart';
import 'package:client_app/app/services/storage_service.dart';

String _makeJwt(Map<String, dynamic> payload) {
  final header = base64Url.encode(utf8.encode(jsonEncode({'alg': 'HS256', 'typ': 'JWT'})));
  final body = base64Url.encode(utf8.encode(jsonEncode(payload)));
  return '$header.$body.signature';
}

class _FakeAuthRepository extends AuthRepository {
  Future<Map<String, dynamic>> Function(String? accessToken)? onFetchMe;
  Future<Map<String, dynamic>> Function(String refreshToken, String? deviceInfo)? onRefresh;
  Future<void> Function({
    String? accessToken,
    String? refreshToken,
    String? sessionId,
    String? fcmToken,
    bool allDevices,
  })? onLogout;

  @override
  Future<Map<String, dynamic>> fetchMe({String? accessToken}) {
    return onFetchMe!(accessToken);
  }

  @override
  Future<Map<String, dynamic>> refreshSessionToken({
    required String refreshToken,
    String? deviceInfo,
  }) {
    return onRefresh!(refreshToken, deviceInfo);
  }

  @override
  Future<void> logout({
    String? accessToken,
    String? refreshToken,
    String? sessionId,
    String? fcmToken,
    bool allDevices = false,
  }) async {
    if (onLogout != null) {
      await onLogout!(
        accessToken: accessToken,
        refreshToken: refreshToken,
        sessionId: sessionId,
        fcmToken: fcmToken,
        allDevices: allDevices,
      );
    }
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final Map<String, String> secureStore = {};
  const secureChannel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  const pathProviderChannel = MethodChannel('plugins.flutter.io/path_provider');

  setUpAll(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathProviderChannel, (MethodCall call) async {
      return '.';
    });

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
      const MethodChannel('plugins.flutter.io/google_sign_in'),
      (_) async => null,
    );

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureChannel, (MethodCall call) async {
      final args = Map<String, dynamic>.from((call.arguments as Map?) ?? {});
      switch (call.method) {
        case 'read':
          return secureStore[args['key']];
        case 'write':
          secureStore[args['key']] = args['value']?.toString() ?? '';
          return null;
        case 'delete':
          secureStore.remove(args['key']);
          return null;
        case 'deleteAll':
          secureStore.clear();
          return null;
        case 'readAll':
          return Map<String, String>.from(secureStore);
        default:
          return null;
      }
    });

    await GetStorage.init();
  });

  late _FakeAuthRepository fakeRepo;
  late SecureStorageService secureStorage;
  late StorageService storage;
  late SessionManager sessionManager;
  late AuthService authService;
  late AuthController authController;

  setUp(() async {
    Get.reset();
    secureStore.clear();
    await GetStorage().erase();

    fakeRepo = _FakeAuthRepository();
    secureStorage = Get.put(SecureStorageService(), permanent: true);
    storage = Get.put(StorageService(), permanent: true);
    Get.put(ApiClient(), permanent: true);
    Get.put<AuthRepository>(fakeRepo, permanent: true);
    sessionManager = Get.put(SessionManager(), permanent: true);
    authService = Get.put(AuthService(), permanent: true);
    authController = Get.put(AuthController(), permanent: true);
  });

  tearDown(() async {
    Get.reset();
  });

  test('SecureStorage isolates tokens away from plain GetStorage', () async {
    final token = _makeJwt({'userId': 'u1', 'role': 'customer', 'exp': 4102444800});
    await storage.setToken(token);
    await storage.setRefreshToken('rt-123');

    expect(await secureStorage.getAccessToken(), equals(token));
    expect(await secureStorage.getRefreshToken(), equals('rt-123'));
    expect(GetStorage().read('auth_token'), isNull);
    expect(GetStorage().read('refresh_token'), isNull);
  });

  test('Valid saved token restores session on app restart via /auth/me', () async {
    final futureExp = DateTime.now().toUtc().add(const Duration(hours: 2)).millisecondsSinceEpoch ~/ 1000;
    final accessToken = _makeJwt({'userId': 'u1', 'role': 'customer', 'sid': 'sid-1', 'exp': futureExp});
    final refreshToken = _makeJwt({'userId': 'u1', 'type': 'refresh', 'sid': 'sid-1', 'exp': futureExp + 86400});

    await secureStorage.setAccessToken(accessToken);
    await secureStorage.setRefreshToken(refreshToken);

    fakeRepo.onFetchMe = (_) async => {
          'success': true,
          'data': {
            'user': {'_id': 'u1', 'name': 'Ravi', 'email': 'ravi@example.com', 'role': 'customer'},
            'permissions': ['customer:shop'],
            'session': {'sessionId': 'sid-1'},
          },
        };

    final status = await sessionManager.restoreSession();

    expect(status, SessionStatus.authenticated);
    expect(sessionManager.isServerVerified.value, isTrue);
    expect(sessionManager.isOfflineSession.value, isFalse);
    expect(authController.currentUser.value?.email, 'ravi@example.com');
    expect(authController.dashboardRoute, AppRoutes.main);
  });

  test('Expired access token triggers refresh rotation and keeps user logged in', () async {
    final pastExp = DateTime.now().toUtc().subtract(const Duration(minutes: 10)).millisecondsSinceEpoch ~/ 1000;
    final futureExp = DateTime.now().toUtc().add(const Duration(hours: 2)).millisecondsSinceEpoch ~/ 1000;
    final expiredAccess = _makeJwt({'userId': 'u1', 'role': 'customer', 'sid': 'sid-1', 'exp': pastExp});
    final validRefresh = _makeJwt({'userId': 'u1', 'type': 'refresh', 'sid': 'sid-1', 'exp': futureExp});
    final rotatedAccess = _makeJwt({'userId': 'u1', 'role': 'customer', 'sid': 'sid-2', 'exp': futureExp});
    final rotatedRefresh = _makeJwt({'userId': 'u1', 'type': 'refresh', 'sid': 'sid-2', 'exp': futureExp + 86400});

    await secureStorage.setAccessToken(expiredAccess);
    await secureStorage.setRefreshToken(validRefresh);

    fakeRepo.onRefresh = (rt, _) async {
      expect(rt, validRefresh);
      return {
        'success': true,
        'data': {
          'token': rotatedAccess,
          'refreshToken': rotatedRefresh,
          'sessionId': 'sid-2',
          'user': {'_id': 'u1', 'name': 'Ravi', 'email': 'ravi@example.com', 'role': 'customer'},
          'permissions': ['customer:shop'],
        },
      };
    };

    final status = await sessionManager.restoreSession();

    expect(status, SessionStatus.authenticated);
    expect(await secureStorage.getAccessToken(), rotatedAccess);
    expect(await secureStorage.getRefreshToken(), rotatedRefresh);
    expect(await secureStorage.getSessionId(), 'sid-2');
  });

  test('Revoked refresh token clears session and sets unauthenticated', () async {
    final pastExp = DateTime.now().toUtc().subtract(const Duration(minutes: 10)).millisecondsSinceEpoch ~/ 1000;
    final futureExp = DateTime.now().toUtc().add(const Duration(days: 10)).millisecondsSinceEpoch ~/ 1000;
    await secureStorage.setAccessToken(_makeJwt({'userId': 'u1', 'exp': pastExp}));
    await secureStorage.setRefreshToken(_makeJwt({'userId': 'u1', 'type': 'refresh', 'exp': futureExp}));

    fakeRepo.onRefresh = (_, __) async =>
        throw AuthRejectedException('Refresh token has been revoked', statusCode: 401);

    final status = await sessionManager.restoreSession();

    expect(status, SessionStatus.unauthenticated);
    expect(await secureStorage.getAccessToken(), isNull);
    expect(await secureStorage.getRefreshToken(), isNull);
    expect(authController.isLoggedIn, isFalse);
  });

  test('Offline startup preserves encrypted session cleanly without trusting unverified claims', () async {
    final futureExp = DateTime.now().toUtc().add(const Duration(hours: 2)).millisecondsSinceEpoch ~/ 1000;
    final accessToken = _makeJwt({'userId': 'u1', 'role': 'customer', 'exp': futureExp});
    final refreshToken = _makeJwt({'userId': 'u1', 'type': 'refresh', 'exp': futureExp + 86400});

    await secureStorage.setAccessToken(accessToken);
    await secureStorage.setRefreshToken(refreshToken);
    storage.userData = {'_id': 'u1', 'name': 'Ravi Offline', 'email': 'ravi@example.com', 'role': 'customer'};

    fakeRepo.onFetchMe = (_) async => throw AuthNetworkException('Offline');

    final status = await sessionManager.restoreSession();

    expect(status, SessionStatus.offlineCached);
    expect(sessionManager.isOfflineSession.value, isTrue);
    expect(sessionManager.isServerVerified.value, isFalse);
    expect(await secureStorage.getAccessToken(), accessToken);
    expect(await secureStorage.getRefreshToken(), refreshToken);
  });

  testWidgets('Manual logout revokes server session, disconnects sockets, clears storage, and routes to /login', (tester) async {
    final futureExp = DateTime.now().toUtc().add(const Duration(hours: 2)).millisecondsSinceEpoch ~/ 1000;
    final accessToken = _makeJwt({'userId': 'u1', 'role': 'customer', 'sid': 'sid-9', 'exp': futureExp});
    await secureStorage.setAccessToken(accessToken);
    await secureStorage.setRefreshToken('rt-9');
    await secureStorage.setSessionId('sid-9');

    bool socketDisconnected = false;
    bool serverLogoutCalled = false;
    sessionManager.registerSocketDisconnectHook(() {
      socketDisconnected = true;
    });
    fakeRepo.onLogout = ({accessToken, refreshToken, sessionId, fcmToken, allDevices = false}) async {
      serverLogoutCalled = true;
      expect(sessionId, 'sid-9');
    };

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.main,
        getPages: [
          GetPage(name: AppRoutes.main, page: () => const Scaffold(body: Text('Dashboard'))),
          GetPage(name: AppRoutes.login, page: () => const Scaffold(body: Text('Login'))),
        ],
      ),
    );

    await authService.logout();
    await tester.pumpAndSettle();

    expect(serverLogoutCalled, isTrue);
    expect(socketDisconnected, isTrue);
    expect(await secureStorage.getAccessToken(), isNull);
    expect(await secureStorage.getRefreshToken(), isNull);
    expect(Get.currentRoute, AppRoutes.login);
  });

  testWidgets('SplashController navigates directly to dashboard when session restores without showing login', (tester) async {
    final futureExp = DateTime.now().toUtc().add(const Duration(hours: 2)).millisecondsSinceEpoch ~/ 1000;
    await secureStorage.setAccessToken(_makeJwt({'userId': 'u1', 'role': 'customer', 'exp': futureExp}));
    await secureStorage.setRefreshToken(_makeJwt({'userId': 'u1', 'type': 'refresh', 'exp': futureExp + 86400}));

    fakeRepo.onFetchMe = (_) async => {
          'success': true,
          'data': {
            'user': {'_id': 'u1', 'name': 'Ravi', 'email': 'ravi@example.com', 'role': 'customer'},
            'permissions': ['customer:shop'],
          },
        };

    await tester.pumpWidget(
      GetMaterialApp(
        initialRoute: AppRoutes.splash,
        getPages: [
          GetPage(
            name: AppRoutes.splash,
            page: () => const Scaffold(body: Text('Splash')),
            binding: BindingsBuilder(() {
              Get.put(SplashController());
            }),
          ),
          GetPage(name: AppRoutes.main, page: () => const Scaffold(body: Text('Main Dashboard'))),
          GetPage(name: AppRoutes.login, page: () => const Scaffold(body: Text('Login'))),
        ],
      ),
    );

    await tester.pump(const Duration(milliseconds: 950));
    await tester.pumpAndSettle();

    expect(Get.currentRoute, AppRoutes.main);
    expect(find.text('Main Dashboard'), findsOneWidget);
  });
}
