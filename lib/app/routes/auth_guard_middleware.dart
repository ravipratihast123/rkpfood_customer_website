import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../modules/auth/auth_controller.dart';
import '../services/session_manager.dart';
import 'app_routes.dart';

/// Central route guard for the Flutter Web website.
///
/// Every protected route carries this middleware. Direct URL navigation and
/// browser refresh enter through [AppRoutes.webAuthCheck] first, so protected
/// screens are never built before the backend session check completes.
/// Native Android/iOS navigation is unchanged.
class AuthGuardMiddleware extends GetMiddleware {
  AuthGuardMiddleware();

  /// Browser path captured before Flutter starts routing.
  static String get initialLocation => WebRoutePolicy.initialLocation;
  static set initialLocation(String value) =>
      WebRoutePolicy.initialLocation = value;

  /// Screens that do not need a signed-in customer.
  static const Set<String> publicPaths = WebRoutePolicy.publicPaths;

  static String captureInitialLocation() {
    if (!kIsWeb) return AppRoutes.webHome;
    final uri = Uri.base;
    final path = uri.path.isEmpty ? AppRoutes.webHome : uri.path;
    initialLocation = uri.hasQuery ? '$path?${uri.query}' : path;
    return initialLocation;
  }

  static bool isPublicPath(String? path) => WebRoutePolicy.isPublicPath(path);

  static bool isAuthScreen(String? path) => WebRoutePolicy.isAuthScreen(path);

  @override
  RouteSettings? redirect(String? route) {
    if (!kIsWeb) return null;

    final rawRoute = (route == null || route.isEmpty) ? AppRoutes.webHome : route;
    final path = Uri.parse(rawRoute).path;
    if (isPublicPath(path)) return null;

    if (!Get.isRegistered<AuthController>() ||
        !Get.isRegistered<SessionManager>()) {
      return const RouteSettings(name: AppRoutes.webAuthCheck);
    }

    final auth = Get.find<AuthController>();
    if (auth.canAccessWebsite) return null;

    if (auth.sessionStatus.value == SessionStatus.unknown) {
      auth.stashNextRoute(rawRoute);
      return const RouteSettings(name: AppRoutes.webAuthCheck);
    }

    // Unauthenticated, expired, logging out, or not a customer account.
    return const RouteSettings(name: AppRoutes.login);
  }
}
