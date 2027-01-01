import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

/// Owns the single native Razorpay SDK instance for the app.
///
/// Razorpay is initialized only once and its payment events are shared through
/// streams. Controllers subscribe and unsubscribe; the native instance stays
/// alive so a second screen cannot replace the SDK listeners.
class RazorpayNativeService extends GetxService {
  Razorpay? _razorpay;

  final StreamController<PaymentSuccessResponse> _successController =
      StreamController<PaymentSuccessResponse>.broadcast();
  final StreamController<PaymentFailureResponse> _errorController =
      StreamController<PaymentFailureResponse>.broadcast();
  final StreamController<ExternalWalletResponse> _walletController =
      StreamController<ExternalWalletResponse>.broadcast();

  bool get isSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  bool get isInitialized => _razorpay != null;

  Stream<PaymentSuccessResponse> get onSuccess => _successController.stream;
  Stream<PaymentFailureResponse> get onError => _errorController.stream;
  Stream<ExternalWalletResponse> get onExternalWallet =>
      _walletController.stream;

  /// Creates the Razorpay instance once and registers all three listeners.
  void ensureInitialized() {
    if (_razorpay != null || !isSupported) return;

    final razorpay = Razorpay();
    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, (dynamic response) {
      if (response is PaymentSuccessResponse && !_successController.isClosed) {
        _successController.add(response);
      }
    });
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, (dynamic response) {
      if (response is PaymentFailureResponse && !_errorController.isClosed) {
        _errorController.add(response);
      }
    });
    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, (dynamic response) {
      if (response is ExternalWalletResponse && !_walletController.isClosed) {
        _walletController.add(response);
      }
    });
    _razorpay = razorpay;
  }

  /// Opens native Checkout. Returns false when the SDK cannot start.
  bool open(Map<String, dynamic> options) {
    ensureInitialized();
    final razorpay = _razorpay;
    if (razorpay == null) return false;
    razorpay.open(options);
    return true;
  }

  @override
  void onClose() {
    _razorpay?.clear();
    _razorpay = null;
    _successController.close();
    _errorController.close();
    _walletController.close();
    super.onClose();
  }
}
