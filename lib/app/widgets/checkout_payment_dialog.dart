import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../modules/checkout/checkout_controller.dart';

/// Shows every checkout payment state on Android and Web:
/// creating order, opening checkout, processing, verifying, success,
/// failed, cancelled, verification pending and network error.
class CheckoutPaymentDialog extends StatelessWidget {
  const CheckoutPaymentDialog({super.key, required this.controller});

  final CheckoutController controller;

  String _title(CheckoutPaymentStage stage) {
    switch (stage) {
      case CheckoutPaymentStage.creatingOrder:
        return 'Creating Order';
      case CheckoutPaymentStage.openingCheckout:
        return 'Opening Razorpay Checkout';
      case CheckoutPaymentStage.processingPayment:
        return 'Payment Processing';
      case CheckoutPaymentStage.verifying:
        return 'Verifying Payment';
      case CheckoutPaymentStage.success:
        return 'Payment Successful';
      case CheckoutPaymentStage.failed:
        return 'Payment Failed';
      case CheckoutPaymentStage.cancelled:
        return 'Payment Cancelled';
      case CheckoutPaymentStage.verificationPending:
        return 'Verification Pending';
      case CheckoutPaymentStage.networkError:
        return 'Network Error';
      case CheckoutPaymentStage.idle:
        return 'Payment';
    }
  }

  bool _isBusy(CheckoutPaymentStage stage) {
    return stage == CheckoutPaymentStage.creatingOrder ||
        stage == CheckoutPaymentStage.openingCheckout ||
        stage == CheckoutPaymentStage.processingPayment ||
        stage == CheckoutPaymentStage.verifying;
  }

  bool _isFailure(CheckoutPaymentStage stage) {
    return stage == CheckoutPaymentStage.failed ||
        stage == CheckoutPaymentStage.cancelled ||
        stage == CheckoutPaymentStage.verificationPending ||
        stage == CheckoutPaymentStage.networkError;
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final stage = controller.paymentStage.value;
      final message = _isFailure(stage)
          ? controller.paymentFailureMessage.value
          : controller.paymentStatusMessage.value;

      return AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(_title(stage)),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (_isBusy(stage)) ...[
                const Icon(Icons.hourglass_top_rounded,
                    size: 48, color: Colors.blueGrey),
                const SizedBox(height: 16),
                const SizedBox(
                  width: 180,
                  child: LinearProgressIndicator(minHeight: 4),
                ),
              ] else if (stage == CheckoutPaymentStage.success) ...[
                const Icon(Icons.check_circle, color: Colors.green, size: 56),
              ] else if (_isFailure(stage)) ...[
                Icon(
                  stage == CheckoutPaymentStage.cancelled
                      ? Icons.cancel_outlined
                      : (stage == CheckoutPaymentStage.verificationPending
                          ? Icons.hourglass_bottom_rounded
                          : Icons.error_outline),
                  color: stage == CheckoutPaymentStage.verificationPending
                      ? Colors.orange
                      : Colors.red,
                  size: 56,
                ),
              ],
              const SizedBox(height: 14),
              Text(
                message.isEmpty ? _title(stage) : message,
                textAlign: TextAlign.center,
              ),
              if (stage == CheckoutPaymentStage.processingPayment) ...[
                const SizedBox(height: 8),
                const Text(
                  'Do not close this window while payment is in progress.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ],
          ),
        ),
        actions: _buildActions(stage),
      );
    });
  }

  List<Widget> _buildActions(CheckoutPaymentStage stage) {
    if (stage == CheckoutPaymentStage.success) {
      return [
        ElevatedButton(
          onPressed: controller.finishPaymentAndNavigate,
          child: const Text('Continue'),
        ),
      ];
    }

    if (_isFailure(stage)) {
      final isVerificationPending =
          stage == CheckoutPaymentStage.verificationPending;
      return [
        TextButton(
          onPressed: () {
            controller.cancelPayment();
          },
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: () {
            controller.retryPayment();
          },
          child: Text(
            isVerificationPending && controller.hasPendingVerification
                ? 'Retry Verification'
                : 'Retry Payment',
          ),
        ),
      ];
    }

    return const [];
  }
}
