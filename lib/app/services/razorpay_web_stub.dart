// Razorpay Web Standard Checkout is only available on Flutter Web.

Future<bool> ensureRazorpayWebSdkLoaded() async => false;

void openRazorpayWebCheckout({
  required Map<String, dynamic> options,
  required void Function(Map<String, dynamic> response) onSuccess,
  required void Function(String reason) onFailure,
  required void Function(String reason) onDismiss,
}) {
  onFailure('Razorpay Web Checkout is not available on this platform.');
}
