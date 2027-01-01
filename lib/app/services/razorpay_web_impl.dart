import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

@JS('Razorpay')
external JSAny? get _razorpayGlobal;

@JS('rkpRazorpayBridge.open')
external void _bridgeOpen(
  JSAny? options,
  JSFunction onSuccess,
  JSFunction onFailure,
  JSFunction onDismiss,
);

const String _checkoutScriptUrl = 'https://checkout.razorpay.com/v1/checkout.js';
const String _scriptMarker = 'data-razorpay-checkout';

Future<bool>? _loadingFuture;

bool _isSdkAvailable() {
  try {
    return _razorpayGlobal != null;
  } catch (_) {
    return false;
  }
}

/// Loads the official Razorpay checkout.js once and waits until
/// window.Razorpay exists.
Future<bool> ensureRazorpayWebSdkLoaded() {
  if (_isSdkAvailable()) return Future<bool>.value(true);
  return _loadingFuture ??= _loadScript();
}

Future<bool> _loadScript() async {
  try {
    final existing = web.document.querySelector('script[$_scriptMarker]');
    if (existing == null) {
      final script =
          web.document.createElement('script') as web.HTMLScriptElement;
      final completer = Completer<bool>();
      script.src = _checkoutScriptUrl;
      script.async = true;
      script.setAttribute(_scriptMarker, 'true');
      script.onload = ((web.Event _) {
        if (!completer.isCompleted) completer.complete(_isSdkAvailable());
      }).toJS;
      script.onerror = ((web.Event _) {
        if (!completer.isCompleted) completer.complete(false);
      }).toJS;
      web.document.head?.appendChild(script);

      final loaded = await completer.future.timeout(
        const Duration(seconds: 20),
        onTimeout: () => false,
      );
      if (!loaded) _loadingFuture = null;
      return loaded;
    }

    // Script tag exists but may still be loading.
    for (var i = 0; i < 100; i++) {
      if (_isSdkAvailable()) return true;
      await Future<void>.delayed(const Duration(milliseconds: 150));
    }
    _loadingFuture = null;
    return false;
  } catch (_) {
    _loadingFuture = null;
    return false;
  }
}

void openRazorpayWebCheckout({
  required Map<String, dynamic> options,
  required void Function(Map<String, dynamic> response) onSuccess,
  required void Function(String reason) onFailure,
  required void Function(String reason) onDismiss,
}) {
  void handleSuccess(JSAny? data) {
    final map = <String, dynamic>{};
    try {
      final dart = data?.dartify();
      if (dart is Map) {
        map.addAll(Map<String, dynamic>.from(dart));
      }
    } catch (_) {}
    onSuccess(map);
  }

  void handleFailure(JSAny? reason) {
    String message = 'Payment failed. Please try again.';
    try {
      final dart = reason?.dartify();
      if (dart is String && dart.trim().isNotEmpty) message = dart.trim();
    } catch (_) {}
    onFailure(message);
  }

  void handleDismiss(JSAny? reason) {
    String message = 'Payment was cancelled or the checkout window was closed.';
    try {
      final dart = reason?.dartify();
      if (dart is String && dart.trim().isNotEmpty) message = dart.trim();
    } catch (_) {}
    onDismiss(message);
  }

  try {
    _bridgeOpen(
      options.jsify(),
      handleSuccess.toJS,
      handleFailure.toJS,
      handleDismiss.toJS,
    );
  } catch (_) {
    onFailure('Unable to open Razorpay Checkout. Please reload the page and try again.');
  }
}
