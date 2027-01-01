import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../data/repositories/auth_repository.dart';
import '../modules/web/controllers/web_shell_controller.dart';
import '../modules/auth/auth_controller.dart';
import '../modules/cart/cart_controller.dart';
import '../modules/wishlist/wishlist_controller.dart';
import '../modules/compare/compare_controller.dart';
import '../services/api_client.dart';
import '../services/auth_service.dart';
import '../services/connectivity_service.dart';
import '../services/notification_service.dart';
import 'package:rkp_localization/rkp_localization.dart';
import '../services/razorpay_native_service.dart';
import '../services/realtime_service.dart';
import '../services/secure_storage_service.dart';
import '../services/session_manager.dart';
import '../services/storage_service.dart';

class InitialBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<SecureStorageService>()) {
      Get.put(SecureStorageService(), permanent: true);
    }
    if (!Get.isRegistered<StorageService>()) {
      Get.put(StorageService(), permanent: true);
    }
    if (!Get.isRegistered<ConnectivityService>()) {
      Get.put(ConnectivityService(), permanent: true);
    }
    if (!Get.isRegistered<ApiClient>()) {
      Get.put(ApiClient(), permanent: true);
    }
    if (!Get.isRegistered<AuthRepository>()) {
      Get.put(AuthRepository(), permanent: true);
    }
    if (!Get.isRegistered<SessionManager>()) {
      Get.put(SessionManager(), permanent: true);
    }
    if (!Get.isRegistered<AuthService>()) {
      Get.put(AuthService(), permanent: true);
    }
    if (!Get.isRegistered<AuthController>()) {
      Get.put(AuthController(), permanent: true);
    }
    if (!Get.isRegistered<NotificationService>()) {
      // Register synchronously so widgets (for example the unread badge Obx on
      // Home) can always find the service on their first build. The async
      // permission/FCM setup runs in the background.
      final notificationService = NotificationService();
      Get.put(notificationService, permanent: true);
      notificationService.init();
    }
    if (!Get.isRegistered<RealtimeService>()) {
      Get.putAsync(() => RealtimeService().init(), permanent: true);
    }
    if (!Get.isRegistered<RazorpayNativeService>()) {
      // Holds the single native Razorpay instance. It initializes lazily on
      // Android/iOS only.
      Get.put(RazorpayNativeService(), permanent: true);
    }

    // Cart and wishlist are app-wide state: product cards, badges and screens
    // all read the same instances.
    if (!Get.isRegistered<CartController>()) {
      Get.put(CartController(), permanent: true);
    }
    if (!Get.isRegistered<LocaleController>()) {
      Get.put<LocaleController>(LocaleController(), permanent: true);
    }
    final localeController = Get.find<LocaleController>();
    localeController.onLanguageChanged = (code) async {
      try {
        await Get.find<ApiClient>().put('/auth/language-preference', data: {'language': code});
      } catch (_) {}
    };
    if (!Get.isRegistered<WishlistController>()) {
      Get.put(WishlistController(), permanent: true);
    }
    if (!Get.isRegistered<CompareController>()) {
      Get.put(CompareController(), permanent: true);
    }

    // Website header / mega menu state (Flutter Web only).
    if (kIsWeb && !Get.isRegistered<WebShellController>()) {
      Get.put(WebShellController(), permanent: true);
    }
  }
}
