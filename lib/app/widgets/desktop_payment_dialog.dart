import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

enum DesktopPaymentPhase {
  openingBrowser,
  awaitingVerification,
  verifying,
  verified,
  failed,
  cancelled,
  launchError,
}

class DesktopPaymentResult {
  final bool verified;
  final bool retryRequested;
  final String status;
  final String? failureReason;
  final Map<String, dynamic>? payload;

  const DesktopPaymentResult({
    required this.verified,
    required this.status,
    this.retryRequested = false,
    this.failureReason,
    this.payload,
  });
}

Future<DesktopPaymentResult?> showDesktopPaymentDialog({
  required BuildContext context,
  required String checkoutUrl,
  required String razorpayOrderId,
  required num amountPaise,
  required String title,
  Future<bool> Function(Uri uri)? openCheckout,
  required Future<Map<String, dynamic>> Function({required bool reconcile}) checkStatus,
}) {
  return showDialog<DesktopPaymentResult>(
    context: context,
    barrierDismissible: false,
    builder: (_) => _DesktopPaymentDialog(
      checkoutUrl: checkoutUrl,
      razorpayOrderId: razorpayOrderId,
      amountPaise: amountPaise,
      title: title,
      openCheckout: openCheckout,
      checkStatus: checkStatus,
    ),
  );
}

bool isValidCheckoutUri(Uri? uri) {
  if (uri == null || !uri.isAbsolute || uri.host.isEmpty) return false;
  if (uri.scheme == 'https') return true;
  if (uri.scheme == 'http') {
    final host = uri.host.toLowerCase();
    return host == 'localhost' || host == '127.0.0.1' || host == '10.0.2.2';
  }
  return false;
}

class _DesktopPaymentDialog extends StatefulWidget {
  final String checkoutUrl;
  final String razorpayOrderId;
  final num amountPaise;
  final String title;
  final Future<bool> Function(Uri uri)? openCheckout;
  final Future<Map<String, dynamic>> Function({required bool reconcile}) checkStatus;

  const _DesktopPaymentDialog({
    required this.checkoutUrl,
    required this.razorpayOrderId,
    required this.amountPaise,
    required this.title,
    this.openCheckout,
    required this.checkStatus,
  });

  @override
  State<_DesktopPaymentDialog> createState() => _DesktopPaymentDialogState();
}

class _DesktopPaymentDialogState extends State<_DesktopPaymentDialog>
    with WidgetsBindingObserver {
  DesktopPaymentPhase _phase = DesktopPaymentPhase.openingBrowser;
  String? _statusMessage;
  String? _errorDetail;
  Map<String, dynamic>? _verifiedPayload;
  Timer? _pollTimer;
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _launchCheckoutBrowser();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollTimer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        (_phase == DesktopPaymentPhase.awaitingVerification ||
            _phase == DesktopPaymentPhase.openingBrowser)) {
      _verifyNow(silent: true, reconcile: true);
    }
  }

  Future<void> _launchCheckoutBrowser() async {
    setState(() {
      _phase = DesktopPaymentPhase.openingBrowser;
      _statusMessage = 'Opening Razorpay Checkout in your default browser...';
      _errorDetail = null;
    });

    final uri = Uri.tryParse(widget.checkoutUrl);
    if (!isValidCheckoutUri(uri)) {
      setState(() {
        _phase = DesktopPaymentPhase.launchError;
        _errorDetail =
            'Invalid or insecure checkout URL received from server.';
      });
      return;
    }

    try {
      bool launched;
      if (widget.openCheckout != null) {
        launched = await widget.openCheckout!(uri!);
      } else {
        final supported = await canLaunchUrl(uri!);
        if (!supported) {
          setState(() {
            _phase = DesktopPaymentPhase.launchError;
            _errorDetail =
                'No default web browser was found to open the checkout page.';
          });
          return;
        }

        launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      }
      if (!launched) {
        setState(() {
          _phase = DesktopPaymentPhase.launchError;
          _errorDetail =
              'The browser blocked the Razorpay tab. Tap Retry to open it.';
        });
        return;
      }

      if (!mounted) return;
      setState(() {
        _phase = DesktopPaymentPhase.awaitingVerification;
        _statusMessage =
            'Complete your payment in the opened browser tab, then return here.';
      });
      _startPolling();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _phase = DesktopPaymentPhase.launchError;
        _errorDetail = 'Browser launch error: $e';
      });
    }
  }

  void _startPolling() {
    _pollTimer?.cancel();
    int attempts = 0;
    _pollTimer = Timer.periodic(const Duration(milliseconds: 2500), (timer) {
      attempts++;
      if (!mounted || attempts > 120) {
        timer.cancel();
        return;
      }
      if (_phase == DesktopPaymentPhase.awaitingVerification ||
          _phase == DesktopPaymentPhase.verifying) {
        _verifyNow(silent: true, reconcile: attempts % 6 == 0);
      }
    });
  }

  Future<void> _verifyNow({bool silent = false, bool reconcile = true}) async {
    if (_isChecking || !mounted) return;
    _isChecking = true;
    if (!silent) {
      setState(() {
        _phase = DesktopPaymentPhase.verifying;
        _statusMessage = 'Verifying payment status with server...';
      });
    }

    try {
      final result = await widget.checkStatus(reconcile: reconcile);
      if (!mounted) return;

      final status = (result['status'] ?? '').toString().toLowerCase();
      final isVerified = result['verified'] == true || status == 'success';

      if (isVerified) {
        _pollTimer?.cancel();
        setState(() {
          _phase = DesktopPaymentPhase.verified;
          _verifiedPayload = result;
          _statusMessage = 'Payment verified and confirmed!';
        });
      } else if (status == 'failed') {
        _pollTimer?.cancel();
        setState(() {
          _phase = DesktopPaymentPhase.failed;
          _errorDetail = result['failureReason']?.toString() ??
              'Payment failed on Razorpay.';
        });
      } else if (status == 'cancelled') {
        _pollTimer?.cancel();
        setState(() {
          _phase = DesktopPaymentPhase.cancelled;
          _errorDetail = 'Checkout window was closed or cancelled.';
        });
      } else if (!silent) {
        setState(() {
          _phase = DesktopPaymentPhase.awaitingVerification;
          _statusMessage =
              'Payment is still pending confirmation. Complete payment in browser or retry.';
        });
      }
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() {
          _phase = DesktopPaymentPhase.awaitingVerification;
          _statusMessage =
              'Could not verify yet (${e.toString().replaceFirst('Exception: ', '')}). Check your network and try again.';
        });
      }
    } finally {
      _isChecking = false;
    }
  }

  Future<void> _copyCheckoutUrl() async {
    await Clipboard.setData(ClipboardData(text: widget.checkoutUrl));
    if (!mounted) return;
    setState(() {
      _statusMessage =
          'Checkout link copied to clipboard. Open it in any browser to pay.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final amountInRupees = (widget.amountPaise / 100).toStringAsFixed(2);
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(widget.title),
      content: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              '₹$amountInRupees',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Text(
              'Order Ref: ${widget.razorpayOrderId}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 20),
            _buildBody(),
          ],
        ),
      ),
      actions: _buildActions(),
    );
  }

  Widget _buildBody() {
    switch (_phase) {
      case DesktopPaymentPhase.openingBrowser:
      case DesktopPaymentPhase.awaitingVerification:
      case DesktopPaymentPhase.verifying:
        return Column(
          children: [
            const Icon(Icons.hourglass_top_rounded,
                size: 48, color: Colors.blueGrey),
            const SizedBox(height: 16),
            Text(
              _statusMessage ?? 'Processing payment...',
              textAlign: TextAlign.center,
            ),
          ],
        );
      case DesktopPaymentPhase.verified:
        return Column(
          children: [
            const Icon(Icons.check_circle, color: Colors.green, size: 56),
            const SizedBox(height: 12),
            Text(
              _statusMessage ?? 'Payment Verified!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                color: Colors.green,
                fontSize: 16,
              ),
            ),
          ],
        );
      case DesktopPaymentPhase.failed:
      case DesktopPaymentPhase.cancelled:
      case DesktopPaymentPhase.launchError:
        return Column(
          children: [
            Icon(
              _phase == DesktopPaymentPhase.cancelled
                  ? Icons.cancel_outlined
                  : Icons.error_outline,
              color: Colors.red,
              size: 56,
            ),
            const SizedBox(height: 12),
            Text(
              _phase == DesktopPaymentPhase.cancelled
                  ? 'Payment Cancelled'
                  : (_phase == DesktopPaymentPhase.launchError
                      ? 'Could Not Open Browser'
                      : 'Payment Failed'),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.red,
                fontSize: 16,
              ),
            ),
            if (_errorDetail != null) ...[
              const SizedBox(height: 8),
              Text(
                _errorDetail!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13),
              ),
            ],
          ],
        );
    }
  }

  List<Widget> _buildActions() {
    switch (_phase) {
      case DesktopPaymentPhase.verified:
        return [
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(
              DesktopPaymentResult(
                verified: true,
                status: 'success',
                payload: _verifiedPayload,
              ),
            ),
            child: const Text('Continue'),
          ),
        ];
      case DesktopPaymentPhase.failed:
      case DesktopPaymentPhase.cancelled:
        return [
          TextButton(
            onPressed: () => Navigator.of(context).pop(
              DesktopPaymentResult(
                verified: false,
                status: _phase == DesktopPaymentPhase.cancelled
                    ? 'cancelled'
                    : 'failed',
                failureReason: _errorDetail,
              ),
            ),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(context).pop(
              DesktopPaymentResult(
                verified: false,
                retryRequested: true,
                status: _phase == DesktopPaymentPhase.cancelled
                    ? 'cancelled'
                    : 'failed',
              ),
            ),
            child: const Text('Retry Payment'),
          ),
        ];
      case DesktopPaymentPhase.launchError:
        return [
          TextButton(
            onPressed: _copyCheckoutUrl,
            child: const Text('Copy URL'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(
              DesktopPaymentResult(
                verified: false,
                status: 'launch_error',
                failureReason: _errorDetail,
              ),
            ),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: _launchCheckoutBrowser,
            child: const Text('Retry'),
          ),
        ];
      case DesktopPaymentPhase.openingBrowser:
      case DesktopPaymentPhase.awaitingVerification:
      case DesktopPaymentPhase.verifying:
        return [
          TextButton(
            onPressed: _launchCheckoutBrowser,
            child: const Text('Reopen Browser'),
          ),
          TextButton(
            onPressed: () {
              _pollTimer?.cancel();
              Navigator.of(context).pop(
                const DesktopPaymentResult(
                  verified: false,
                  status: 'cancelled',
                ),
              );
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => _verifyNow(silent: false),
            child: const Text('Verify Payment'),
          ),
        ];
    }
  }
}
