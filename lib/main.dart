import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'firebase_options.dart';

import 'app/services/notification_service.dart';
import 'app/core/utils/url_strategy.dart';

import 'app/routes/app_pages.dart';
import 'app/routes/app_routes.dart';
import 'app/routes/auth_guard_middleware.dart';
import 'app/modules/web/adaptive_views.dart';
import 'app/theme/app_theme.dart';
import 'app/bindings/initial_binding.dart';
import 'app/services/secure_storage_service.dart';
import 'app/services/storage_service.dart';
import 'package:rkp_localization/rkp_localization.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize GetStorage
  await GetStorage.init();

  // Register the FCM background handler before runApp so terminated-app
  // pushes are still delivered. Must be a top-level function.
  if (!kIsWeb) {
    try {
      FirebaseMessaging.onBackgroundMessage(
        firebaseMessagingBackgroundHandler,
      );
    } catch (e) {
      debugPrint('FCM background handler note: $e');
    }
  }

  // Initialize Firebase (safely). A hard timeout keeps startup fast and
  // prevents the splash screen from blocking when Play Services is slow or
  // unavailable (for example on an emulator without Google Play).
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    ).timeout(const Duration(seconds: 8));
    if (!kIsWeb) {
      FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
      await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(!kDebugMode);
    }
  } catch (e) {
    debugPrint('Firebase init note: $e');
  }

  // Handle unhandled asynchronous errors gracefully (e.g. google_fonts network handshake drops)
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('Handled async error: $error');
    return true;
  };

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  // Clean browser URLs on Flutter Web; no-op on mobile.
  configureWebUrlStrategy();
  // Keep the requested browser URL before Flutter routes to the auth gate.
  AuthGuardMiddleware.captureInitialLocation();

  // Initialize core storage services safely before UI boots
  if (!Get.isRegistered<SecureStorageService>()) {
    Get.put(SecureStorageService(), permanent: true);
  }
  if (!Get.isRegistered<StorageService>()) {
    Get.put(StorageService(), permanent: true);
  }
  if (!Get.isRegistered<LocaleController>()) {
    Get.put<LocaleController>(LocaleController(), permanent: true);
  }

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final storageService = Get.find<StorageService>();
    final localeController = Get.find<LocaleController>();

    return Obx(
      () => GetMaterialApp(
        title: kIsWeb
            ? 'R.K.P Food - Online Grocery & Daily Essentials Store'
            : 'R.K.P Food',
        debugShowCheckedModeBanner: false,
        theme: RkpLocaleSupport.withDevanagari(AppTheme.lightTheme),
        darkTheme: RkpLocaleSupport.withDevanagari(AppTheme.darkTheme),
        themeMode: storageService.darkMode.value
            ? ThemeMode.dark
            : ThemeMode.light,
        translations: AppTranslations(),
        locale: LocaleService.localeFor(localeController.languageCode.value),
        fallbackLocale: LocaleService.hindiLocale,
        supportedLocales: RkpLocaleSupport.supportedLocales,
        localizationsDelegates: RkpLocaleSupport.delegates,
        initialRoute: kIsWeb ? AppRoutes.webAuthCheck : AppPages.initial,
        getPages: AppPages.routes,
        unknownRoute: GetPage(
          name: '/notfound',
          page: () => const AdaptiveUnknownRouteView(),
        ),
        initialBinding: InitialBinding(),
        defaultTransition: kIsWeb ? Transition.fadeIn : Transition.cupertino,
        transitionDuration: const Duration(milliseconds: 260),
      ),
    );
  }
}
