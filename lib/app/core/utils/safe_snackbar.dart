import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Displays a snackbar safely without throwing "No Overlay widget found"
/// when called during route transitions, async callbacks, or inactive tabs.
void showSafeSnackbar(
  String title,
  String message, {
  Color? backgroundColor,
  Color? colorText,
  SnackPosition snackPosition = SnackPosition.BOTTOM,
}) {
  try {
    final overlayCtx = Get.overlayContext;
    if (overlayCtx != null && Overlay.maybeOf(overlayCtx) != null) {
      Get.snackbar(
        title,
        message,
        snackPosition: snackPosition,
        backgroundColor: backgroundColor,
        colorText: colorText,
      );
      return;
    }

    final ctx = Get.context;
    if (ctx != null) {
      final messenger = ScaffoldMessenger.maybeOf(ctx);
      if (messenger != null) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: Text('$title: $message', style: TextStyle(color: colorText)),
            backgroundColor: backgroundColor,
          ),
        );
        return;
      }
    }
  } catch (e) {
    debugPrint('Snackbar note: $e');
  }
}
