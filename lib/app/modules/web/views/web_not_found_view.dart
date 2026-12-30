import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../routes/app_routes.dart';
import '../widgets/web_shell.dart';
import '../widgets/web_theme.dart';

/// Professional 404 page for unknown website routes.
class WebNotFoundView extends StatelessWidget {
  const WebNotFoundView({super.key});

  @override
  Widget build(BuildContext context) {
    return WebShell(
      child: WebContainer(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: WebEmptyState(
              icon: Icons.explore_off_outlined,
              title: '404 - Page not found',
              subtitle:
                  'The page you are looking for does not exist or has moved. Check the address or go back to the store home.',
              actionLabel: 'Go to home',
              onAction: () => Get.offAllNamed(AppRoutes.webHome),
            ),
          ),
        ),
      ),
    );
  }
}
