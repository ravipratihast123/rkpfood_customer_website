import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../../../services/session_manager.dart';
import '../controllers/web_shell_controller.dart';
import 'web_theme.dart';

/// Protects website pages that need a signed-in user.
///
/// On a browser refresh the in-memory session is empty, so it first restores
/// the saved session from secure storage (existing SessionManager) and then
/// either shows [child] or sends the visitor to the login page.
class WebAuthGate extends StatefulWidget {
  const WebAuthGate({super.key, required this.child});

  final Widget child;

  @override
  State<WebAuthGate> createState() => _WebAuthGateState();
}

class _WebAuthGateState extends State<WebAuthGate> {
  bool _checking = true;
  bool _allowed = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    if (!Get.isRegistered<SessionManager>()) {
      if (mounted) setState(() => _checking = false);
      return;
    }
    final session = Get.find<SessionManager>();
    var active = session.hasActiveSession;
    if (!active && session.status.value != SessionStatus.unauthenticated) {
      try {
        final status = await session.restoreSession();
        active = status == SessionStatus.authenticated ||
            status == SessionStatus.offlineCached;
      } catch (_) {
        active = false;
      }
    }
    if (!mounted) return;
    if (active) {
      setState(() {
        _allowed = true;
        _checking = false;
      });
    } else {
      setState(() {
        _allowed = false;
        _checking = false;
      });
      Get.offAllNamed(AppRoutes.login);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_checking) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 80),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              WebSkeleton(height: 22, width: 180),
              SizedBox(height: 12),
              WebSkeleton(height: 14, width: 120),
            ],
          ),
        ),
      );
    }
    if (!_allowed) {
      return const SizedBox.shrink();
    }
    return widget.child;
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
