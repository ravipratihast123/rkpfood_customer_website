import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../../auth/auth_controller.dart';
import '../widgets/web_theme.dart';

/// Startup gate for the Flutter Web website.
///
/// Restores and verifies the saved session with the backend before any
/// protected page is built. Then it opens the requested URL (or Home for a
/// signed-in customer) or the Login screen.
class WebAuthCheckView extends StatefulWidget {
  const WebAuthCheckView({super.key});

  @override
  State<WebAuthCheckView> createState() => _WebAuthCheckViewState();
}

class _WebAuthCheckViewState extends State<WebAuthCheckView> {
  bool _started = false;

  @override
  void initState() {
    super.initState();
    Future<void>.microtask(_resolve);
  }

  Future<void> _resolve() async {
    if (_started) return;
    _started = true;
    String target = AppRoutes.login;
    try {
      if (Get.isRegistered<AuthController>()) {
        target = await Get.find<AuthController>().resolveWebInitialRoute();
      }
    } catch (_) {
      target = AppRoutes.login;
    }
    if (!mounted) return;
    if (Get.currentRoute != target) {
      Get.offAllNamed(target);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: WebColors.page,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: WebColors.greenSoft,
                    shape: BoxShape.circle,
                    border: Border.all(color: WebColors.green.withValues(alpha: 0.3)),
                  ),
                  child: const Icon(
                    Icons.eco_rounded,
                    color: WebColors.green,
                    size: 34,
                  ),
                ),
                const SizedBox(height: 18),
                const Text(
                  'Checking your account...',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: WebColors.text,
                  ),
                ),
                const SizedBox(height: 14),
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.6,
                    color: WebColors.green,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
