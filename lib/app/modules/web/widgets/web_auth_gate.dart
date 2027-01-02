import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../../../services/session_manager.dart';
import '../../auth/auth_controller.dart';
import '../controllers/web_shell_controller.dart';
import 'web_theme.dart';

/// Protects website pages that need a signed-in customer.
///
/// The actual decision is made by [AuthGuardMiddleware] during navigation, so
/// this widget only shows a loading state or an empty screen and asks the
/// middleware to move the visitor to Login when needed.
class WebAuthGate extends StatelessWidget {
  const WebAuthGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<AuthController>()) {
      return const SizedBox.shrink();
    }
    final auth = Get.find<AuthController>();

    return Obx(() {
      final status = auth.sessionStatus.value;
      if (status == SessionStatus.unknown ||
          status == SessionStatus.loggingOut) {
        return const Center(
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: 80),
            child: WebSkeleton(height: 22, width: 180),
          ),
        );
      }

      if (auth.canAccessWebsite) {
        return child;
      }

      Future<void>.microtask(() {
        if (Get.currentRoute != AppRoutes.login) {
          Get.offAllNamed(AppRoutes.login);
        }
      });
      return const SizedBox.shrink();
    });
  }
}

/// Keeps the web shell categories fresh after sign-out or a route change.
void ensureWebShellLoaded() {
  if (Get.isRegistered<WebShellController>()) {
    final shell = Get.find<WebShellController>();
    if (shell.categories.isEmpty && !shell.isLoadingCategories.value) {
      shell.loadCategories();
    }
  }
}
