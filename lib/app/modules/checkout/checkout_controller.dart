import 'dart:async';
import 'dart:math';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../core/utils/safe_snackbar.dart';
import '../../data/models/address_model.dart';
import '../../data/repositories/address_repository.dart';
import '../../data/repositories/order_repository.dart';
import '../../services/api_client.dart';
import '../../services/razorpay_native_service.dart';
import '../../services/razorpay_web.dart';
import '../../services/storage_service.dart';
import '../../core/constants/api_constants.dart';
import '../../routes/app_routes.dart';
import '../../widgets/checkout_payment_dialog.dart';
import '../../widgets/desktop_payment_dialog.dart';
import '../cart/cart_controller.dart';

/// Payment stages shown in the checkout payment dialog on all platforms.
enum CheckoutPaymentStage {
  idle,
  creatingOrder,
  openingCheckout,
  processingPayment,
  verifying,
  success,
  failed,
  cancelled,
  verificationPending,
  networkError,
}

class _PendingPaymentSession {
  final String orderId;
  final String razorpayOrderId;
  final int amountPaise;
  final String keyId;
  final String currency;
  final String name;
  final String description;
  final String prefillName;
  final String prefillEmail;
  final String prefillContact;
  final String checkoutUrl;

  const _PendingPaymentSession({
    required this.orderId,
    required this.razorpayOrderId,
    required this.amountPaise,
    required this.keyId,
    required this.currency,
    required this.name,
    required this.description,
    required this.prefillName,
    required this.prefillEmail,
    required this.prefillContact,
    required this.checkoutUrl,
  });
}

class _PaymentVerification {
  final String razorpayOrderId;
  final String razorpayPaymentId;
  final String razorpaySignature;

  const _PaymentVerification({
    required this.razorpayOrderId,
    required this.razorpayPaymentId,
    required this.razorpaySignature,
  });
}

class CheckoutController extends GetxController with WidgetsBindingObserver {
  final AddressRepository _addressRepo = AddressRepository();
  final OrderRepository _orderRepo = OrderRepository();
  final ApiClient _api = Get.find<ApiClient>();

  RazorpayNativeService? _native;
  StreamSubscription<PaymentSuccessResponse>? _nativeSuccessSub;
  StreamSubscription<PaymentFailureResponse>? _nativeErrorSub;
  StreamSubscription<ExternalWalletResponse>? _nativeWalletSub;
  late CartController _cartController;

  bool get _isRazorpayNativeSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  bool get _isWebCheckout => kIsWeb;

  bool get _isDesktopCheckout =>
      !kIsWeb && !_isRazorpayNativeSupported;

  final RxList<AddressModel> addresses = <AddressModel>[].obs;
  final Rx<AddressModel?> selectedAddress = Rx<AddressModel?>(null);

  final couponCodeC = TextEditingController();

  final RxDouble couponDiscount = 0.0.obs;
  final RxBool couponApplied = false.obs;
  final RxBool isLoadingCoupons = false.obs;

  final RxList<Map<String, dynamic>> availableCoupons =
      <Map<String, dynamic>>[].obs;

  final RxString selectedCouponCode = ''.obs;
  final RxString couponError = ''.obs;

  String? _couponReservationId;

  final RxString paymentMethod = 'razorpay'.obs;

  final RxInt walletBalancePaise = 0.obs;
  final RxInt promoWalletBalancePaise = 0.obs;
  final RxInt promoMaxSharePercent = 20.obs;

  final RxBool usePromoWallet = true.obs;
  final RxBool isLoading = true.obs;
  final RxBool isProcessing = false.obs;

  // Payment flow state (drives the checkout payment dialog).
  final Rx<CheckoutPaymentStage> paymentStage = CheckoutPaymentStage.idle.obs;
  final RxString paymentStatusMessage = ''.obs;
  final RxString paymentFailureMessage = ''.obs;

  bool get hasPendingVerification => _pendingVerification != null;

  _PendingPaymentSession? _pendingSession;
  _PaymentVerification? _pendingVerification;
  String? _idempotencyKey;

  bool _verificationInProgress = false;
  bool _paymentAttemptActive = false;
  bool _checkoutDialogOpen = false;
  Timer? _reconcileTimer;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);

    _cartController = Get.find<CartController>();

    if (_isRazorpayNativeSupported) {
      _native = Get.isRegistered<RazorpayNativeService>()
          ? Get.find<RazorpayNativeService>()
          : Get.put(RazorpayNativeService(), permanent: true);
      _native!.ensureInitialized();
      _nativeSuccessSub = _native!.onSuccess.listen(_handlePaymentSuccess);
      _nativeErrorSub = _native!.onError.listen(_handlePaymentError);
      _nativeWalletSub =
          _native!.onExternalWallet.listen(_handleExternalWallet);
    }

    loadAddresses();
    fetchWalletBalance();
    fetchAvailableCoupons();
    unawaited(_recoverPendingPaymentIfAny());
  }

  StorageService? get _storage => Get.isRegistered<StorageService>()
      ? Get.find<StorageService>()
      : null;

  void _savePendingRazorpayOrderId(String? id) {
    _storage?.pendingRazorpayOrderId = id;
  }

  /// Recovers an interrupted checkout (browser refresh / app restart / lost callback)
  /// strictly from the backend Razorpay reconciliation endpoint.
  Future<void> _recoverPendingPaymentIfAny() async {
    final pendingId = _storage?.pendingRazorpayOrderId;
    if (pendingId == null || pendingId.isEmpty) return;
    try {
      final status = await _orderRepo.getCheckoutStatus(
        pendingId,
        reconcile: true,
      );
      final statusText = (status['status'] ?? '').toString().toLowerCase();
      final attemptStatus =
          (status['attemptStatus'] ?? '').toString().toLowerCase();
      final confirmed = (status['verified'] == true ||
              statusText == 'success' ||
              attemptStatus == 'captured') &&
          (status['isBooked'] == true ||
              (status['orderId']?.toString().isNotEmpty ?? false));
      if (confirmed) {
        _savePendingRazorpayOrderId(null);
        await _cartController.loadCart();
        showSafeSnackbar(
          'Order Confirmed',
          'Your previous payment was verified and your order is booked.',
        );
        Get.offNamed(AppRoutes.orderSuccess);
      } else if (['failed', 'expired', 'cancelled'].contains(attemptStatus) ||
          ['failed', 'cancelled'].contains(statusText)) {
        _savePendingRazorpayOrderId(null);
      }
    } catch (_) {
      // Keep the reference so the next visit can retry reconciliation safely.
    }
  }

  // --------------------------------------------------
  // Wallet
  // --------------------------------------------------

  Future<void> fetchWalletBalance() async {
    try {
      final res = await _api.get(ApiConstants.walletBalance);

      final data = Map<String, dynamic>.from(
        res.data['data'] ?? res.data,
      );

      walletBalancePaise.value =
          (data['mainBalancePaise'] as num?)?.toInt() ?? 0;

      promoWalletBalancePaise.value =
          (data['promotionalBalancePaise'] as num?)?.toInt() ?? 0;

      final policy = data['policy'] as Map?;

      if (policy != null &&
          policy['promotionalMaxSharePercent'] is num) {
        promoMaxSharePercent.value =
            (policy['promotionalMaxSharePercent'] as num).toInt();
      }
    } catch (_) {}
  }

  int get usablePromoPaise {
    if (!usePromoWallet.value ||
        promoWalletBalancePaise.value <= 0) {
      return 0;
    }

    final cap =
    ((finalTotal * promoMaxSharePercent.value) / 100).floor();

    return promoWalletBalancePaise.value < cap
        ? promoWalletBalancePaise.value
        : cap;
  }

  int get totalUsableForThisOrderPaise =>
      walletBalancePaise.value + usablePromoPaise;

  // --------------------------------------------------
  // Coupons
  // --------------------------------------------------

  Future<void> fetchAvailableCoupons() async {
    isLoadingCoupons.value = true;

    try {
      final res = await _api.get(
        ApiConstants.availableCoupons,
        queryParameters: {
          'cartTotal': cartTotal,
          'paymentMethod': paymentMethod.value,
        },
      );

      final list = res.data['data'] as List? ?? [];

      availableCoupons.assignAll(
        list
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
      );

      final eligible = availableCoupons
          .where((c) => c['eligible'] == true)
          .toList();

      final current = selectedCouponCode.value;

      final stillValid = eligible.any(
            (c) => c['code']?.toString() == current,
      );

      if (!stillValid) {
        final rec = eligible.firstWhereOrNull(
              (c) => c['recommended'] == true,
        ) ??
            eligible.firstOrNull;

        selectedCouponCode.value =
            rec?['code']?.toString() ?? '';
      }
    } catch (_) {
      // Keep current coupon state.
    } finally {
      isLoadingCoupons.value = false;
    }
  }

  Future<void> applyCoupon({String? overrideCode}) async {
    final code =
    (overrideCode ?? couponCodeC.text).trim().toUpperCase();

    if (code.isEmpty) return;

    couponCodeC.text = code;
    couponError.value = '';

    try {
      final cartItems =
      (_cartController.cart.value?.items ?? [])
          .map((ci) => {
        'product': ci.product?.id,
        'quantity': ci.quantity,
        'price': ci.price,
        'lineSubtotal': ci.price * ci.quantity,
      })
          .toList();

      final response = await _api.post(
        ApiConstants.applyCoupon,
        data: {
          'code': code,
          'cartTotal': cartTotal,
          'paymentMethod': paymentMethod.value,
          if (cartItems.isNotEmpty) 'items': cartItems,
        },
      );

      if (response.data['success'] == true) {
        final data = response.data['data'] as Map? ?? {};

        final rawDiscount =
            (data['discount'] as num?)?.toDouble() ?? 0.0;

        couponDiscount.value = rawDiscount / 100.0;

        _couponReservationId =
            data['reservationId']?.toString();

        selectedCouponCode.value = code;
        couponApplied.value = true;

        showSafeSnackbar(
          'Applied',
          'Coupon $code applied',
        );
      }
    } catch (e) {
      final msg = _serverMessage(
        e,
        'Coupon code is invalid or expired',
      );

      couponError.value = msg;

      showSafeSnackbar(
        'Coupon Not Eligible',
        msg,
      );
    }
  }

  Future<void> removeCoupon() async {
    final resId = _couponReservationId;
    final code = couponCodeC.text.trim();

    couponCodeC.clear();

    couponDiscount.value = 0;
    couponApplied.value = false;
    couponError.value = '';
    selectedCouponCode.value = '';

    _couponReservationId = null;

    try {
      await _api.post(
        ApiConstants.removeCoupon,
        data: {
          if (resId != null) 'reservationId': resId,
          if (code.isNotEmpty) 'code': code,
        },
      );
    } catch (_) {}

    await fetchAvailableCoupons();
  }

  // --------------------------------------------------
  // Address
  // --------------------------------------------------

  Future<void> loadAddresses() async {
    isLoading.value = true;

    try {
      addresses.value = await _addressRepo.getAddresses();

      final defaultAddr =
      addresses.firstWhereOrNull((a) => a.isDefault);

      selectedAddress.value =
          defaultAddr ?? addresses.firstOrNull;
    } catch (_) {
      // Address error handled by UI.
    } finally {
      isLoading.value = false;
    }
  }

  void selectAddress(AddressModel address) {
    selectedAddress.value = address;
  }

  // --------------------------------------------------
  // Amount calculations
  // --------------------------------------------------

  int get cartTotal =>
      _cartController.cart.value?.totalAmount ?? 0;

  double get shippingCharge =>
      cartTotal >= 50000 ? 0 : 4900;

  double get finalTotal =>
      (cartTotal -
          (couponDiscount.value * 100) +
          shippingCharge)
          .clamp(0, double.infinity)
          .toDouble();

  // --------------------------------------------------
  // Error handling
  // --------------------------------------------------

  String _serverMessage(Object e, String fallback) {
    if (e is DioException) {
      final data = e.response?.data;

      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      if (e.response == null) {
        return 'Network error. Check your internet connection and try again.';
      }
      return fallback;
    }

    if (e is Exception) {
      final text = e.toString().replaceFirst('Exception: ', '').trim();
      if (text.isNotEmpty) return text;
    }

    return fallback;
  }

  // --------------------------------------------------
  // Place Order
  // --------------------------------------------------

  Future<void> placeOrder() async {
    if (isProcessing.value || _paymentAttemptActive) return;

    if (selectedAddress.value?.id == null) {
      showSafeSnackbar(
        'Error',
        'Please select a delivery address',
      );
      return;
    }

    if (paymentMethod.value == 'wallet' &&
        totalUsableForThisOrderPaise < finalTotal.round()) {
      showSafeSnackbar(
        'Insufficient Balance',
        'Add money to your wallet to pay with wallet.',
      );
      return;
    }

    isProcessing.value = true;

    if (paymentMethod.value != 'razorpay') {
      await _createOrder();
      return;
    }

    _paymentAttemptActive = true;

    if (_isDesktopCheckout) {
      await _startDesktopCheckout();
      return;
    }

    if (!_openPaymentDialog()) {
      isProcessing.value = false;
      _paymentAttemptActive = false;
      showSafeSnackbar(
        'Payment Error',
        'Unable to show the payment window. Please try again.',
      );
      return;
    }

    await _beginRazorpayCheckout();
  }

  String _newIdempotencyKey() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return 'chk_${DateTime.now().microsecondsSinceEpoch}_$hex';
  }

  bool _openPaymentDialog() {
    if (_checkoutDialogOpen) return true;
    final ctx = Get.overlayContext ?? Get.context;
    if (ctx == null) return false;
    _checkoutDialogOpen = true;
    Get.dialog<void>(
      CheckoutPaymentDialog(controller: this),
      barrierDismissible: false,
    ).whenComplete(() {
      _checkoutDialogOpen = false;
    });
    return true;
  }

  void _closePaymentDialog() {
    if (!_checkoutDialogOpen) return;
    _checkoutDialogOpen = false;
    if (Get.isDialogOpen ?? false) {
      Get.back<void>();
    }
  }

  /// Creates the Razorpay payment attempt (NO booked order yet).
  Future<void> _beginRazorpayCheckout() async {
    _pendingVerification = null;
    paymentStage.value = CheckoutPaymentStage.creatingOrder;
    paymentStatusMessage.value = 'Preparing secure payment session...';
    paymentFailureMessage.value = '';

    try {
      _idempotencyKey ??= _newIdempotencyKey();
      final session = await _orderRepo.createOrderPaymentSession(
        addressId: selectedAddress.value!.id!,
        paymentMethod: paymentMethod.value,
        couponCode: couponApplied.value ? couponCodeC.text.trim() : null,
        reservationId: couponApplied.value ? _couponReservationId : null,
        usePromoWallet: usePromoWallet.value,
        idempotencyKey: _idempotencyKey,
      );

      // Idempotent retry may hit an already-verified, booked order.
      if (session['alreadyPaid'] == true && session['isBooked'] == true) {
        paymentStage.value = CheckoutPaymentStage.success;
        paymentStatusMessage.value =
            'Payment already verified. Your order is booked.';
        return;
      }

      final parsed = _parseSession(session);
      _pendingSession = parsed;
      _savePendingRazorpayOrderId(parsed.razorpayOrderId);
      await _openPendingSession();
    } catch (e) {
      _setFailure(
        CheckoutPaymentStage.networkError,
        _serverMessage(e, 'Could not start payment session. Please try again.'),
      );
    }
  }

  _PendingPaymentSession _parseSession(Map<String, dynamic> session) {
    final orderMap = session['order'] is Map
        ? Map<String, dynamic>.from(session['order'] as Map)
        : <String, dynamic>{};

    // In the payment-first workflow, order is intentionally null until payment
    // capture is independently verified by the backend.
    final createdOrderId = (orderMap['_id'] ??
            orderMap['id'] ??
            session['orderId'] ??
            '')
        .toString();

    final razorpayOrderId = session['razorpayOrderId']?.toString();
    final keyId = (session['keyId'] ?? session['key'])?.toString() ?? '';
    final checkoutUrl = session['checkoutUrl']?.toString().trim() ?? '';
    final amount = session['amount'];

    if (razorpayOrderId == null || razorpayOrderId.isEmpty) {
      throw Exception('Missing Razorpay Order ID');
    }
    if (amount is! num || amount <= 0) {
      throw Exception('Invalid payment amount');
    }
    if (keyId.isEmpty) {
      throw Exception('Payment gateway configuration unavailable');
    }
    if (_isDesktopCheckout && checkoutUrl.isEmpty) {
      throw Exception('Desktop checkout URL is missing');
    }

    final prefill = session['prefill'] is Map
        ? Map<String, dynamic>.from(session['prefill'] as Map)
        : const <String, dynamic>{};

    final orderMapAddress = orderMap['shippingAddress'] is Map
        ? Map<String, dynamic>.from(orderMap['shippingAddress'] as Map)
        : const <String, dynamic>{};

    String readText(dynamic value) {
      if (value == null) return '';
      final text = value.toString().trim();
      return text == 'null' ? '' : text;
    }

    final prefillName = readText(prefill['name']);
    final prefillContact = readText(prefill['contact']);
    final prefillEmail = readText(prefill['email']);
    final orderNumber = readText(session['orderNumber']);

    return _PendingPaymentSession(
      orderId: createdOrderId,
      razorpayOrderId: razorpayOrderId,
      amountPaise: amount.toInt(),
      keyId: keyId,
      currency: readText(session['currency']).isEmpty
          ? 'INR'
          : readText(session['currency']).toUpperCase(),
      name: 'R.K. Fruit Store',
      description: orderNumber.isNotEmpty ? 'Order $orderNumber' : 'Order Payment',
      // Never pass null prefill values to Razorpay Checkout.
      prefillName: prefillName.isNotEmpty
          ? prefillName
          : readText(orderMapAddress['name']),
      prefillEmail: prefillEmail,
      prefillContact: prefillContact.isNotEmpty
          ? prefillContact
          : readText(orderMapAddress['phone']),
      checkoutUrl: checkoutUrl,
    );
  }

  Map<String, dynamic> _buildRazorpayOptions(_PendingPaymentSession session) {
    return {
      'key': session.keyId,
      'amount': session.amountPaise,
      'currency': session.currency,
      'name': session.name,
      'description': session.description,
      'order_id': session.razorpayOrderId,
      'prefill': {
        'name': session.prefillName,
        'email': session.prefillEmail,
        'contact': session.prefillContact,
      },
      'theme': {
        'color': '#00804A',
      },
      'retry': {
        'enabled': true,
        'max_count': 2,
      },
    };
  }

  /// Opens Checkout for the existing pending session (also used by Retry).
  Future<void> _openPendingSession() async {
    final session = _pendingSession;
    if (session == null) {
      await _beginRazorpayCheckout();
      return;
    }

    final options = _buildRazorpayOptions(session);

    if (_isWebCheckout) {
      paymentStage.value = CheckoutPaymentStage.openingCheckout;
      paymentStatusMessage.value = 'Opening Razorpay Checkout...';

      final loaded = await ensureRazorpayWebSdkLoaded();
      if (!loaded) {
        _setFailure(
          CheckoutPaymentStage.networkError,
          'Unable to load Razorpay Checkout. Check your internet connection and tap Retry.',
        );
        return;
      }

      paymentStage.value = CheckoutPaymentStage.processingPayment;
      paymentStatusMessage.value =
          'Complete your payment in Razorpay Checkout.';

      openRazorpayWebCheckout(
        options: options,
        onSuccess: (response) {
          _handlePaymentResult(
            orderId: (response['razorpay_order_id'] ?? '').toString(),
            paymentId: (response['razorpay_payment_id'] ?? '').toString(),
            signature: (response['razorpay_signature'] ?? '').toString(),
          );
        },
        onFailure: (reason) {
          _setFailure(CheckoutPaymentStage.failed, reason);
        },
        onDismiss: (reason) {
          _setFailure(CheckoutPaymentStage.cancelled, reason);
        },
      );
      return;
    }

    // Native Android / iOS.
    if (_native == null) {
      _setFailure(
        CheckoutPaymentStage.failed,
        'Razorpay checkout is not available on this device.',
      );
      return;
    }

    paymentStage.value = CheckoutPaymentStage.processingPayment;
    paymentStatusMessage.value =
        'Complete your payment in Razorpay Checkout.';

    var opened = false;
    try {
      opened = _native!.open(options);
    } catch (_) {
      opened = false;
    }
    if (!opened) {
      _setFailure(
        CheckoutPaymentStage.failed,
        'Unable to open Razorpay Checkout. Please try again.',
      );
    }
  }

  void _handlePaymentResult({
    required String orderId,
    required String paymentId,
    required String signature,
  }) {
    final session = _pendingSession;
    if (session == null || orderId != session.razorpayOrderId) {
      _setFailure(
        CheckoutPaymentStage.failed,
        'Payment order does not match. Please try again.',
      );
      return;
    }

    if (paymentId.isEmpty || signature.isEmpty) {
      _setFailure(
        CheckoutPaymentStage.verificationPending,
        'Payment details are incomplete. Tap Retry Verification, or check your order status.',
      );
      return;
    }

    _pendingVerification = _PaymentVerification(
      razorpayOrderId: orderId,
      razorpayPaymentId: paymentId,
      razorpaySignature: signature,
    );
    unawaited(_verifyOrderPayment(
      razorpayOrderId: orderId,
      razorpayPaymentId: paymentId,
      razorpaySignature: signature,
    ));
  }

  // --------------------------------------------------
  // Verify Payment
  // --------------------------------------------------

  Future<void> _verifyOrderPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    if (_verificationInProgress) return;

    final session = _pendingSession;
    if (session == null) {
      _setFailure(
        CheckoutPaymentStage.verificationPending,
        'Missing order reference. Check your order status before retrying.',
      );
      return;
    }

    if (razorpayOrderId.isEmpty ||
        razorpayPaymentId.isEmpty ||
        razorpaySignature.isEmpty) {
      _setFailure(
        CheckoutPaymentStage.verificationPending,
        'Payment verification details are incomplete. Tap Retry Verification.',
      );
      return;
    }

    if (razorpayOrderId != session.razorpayOrderId) {
      _setFailure(
        CheckoutPaymentStage.failed,
        'Invalid Razorpay order reference.',
      );
      return;
    }

    _verificationInProgress = true;
    paymentStage.value = CheckoutPaymentStage.verifying;
    paymentStatusMessage.value = 'Verifying your payment with the server...';
    paymentFailureMessage.value = '';

    try {
      final verifyRes = await _orderRepo.verifyOrderPayment(
        orderId: session.orderId.isNotEmpty ? session.orderId : null,
        razorpayOrderId: razorpayOrderId,
        razorpayPaymentId: razorpayPaymentId,
        razorpaySignature: razorpaySignature,
      );
      final data = verifyRes['data'] is Map
          ? Map<String, dynamic>.from(verifyRes['data'] as Map)
          : const <String, dynamic>{};
      final booked = data['isBooked'] == true || data['order'] is Map;
      if (!booked) {
        _setFailure(
          CheckoutPaymentStage.verificationPending,
          'Payment received but order booking is still confirming. Tap Retry Verification.',
        );
        return;
      }

      paymentStage.value = CheckoutPaymentStage.success;
      paymentStatusMessage.value =
          'Payment verified and your order is booked.';
    } catch (e) {
      final message = _serverMessage(
        e,
        'Could not verify the payment. Check your connection and tap Retry Verification.',
      );

      // Confirm with the server directly (webhook / reconciliation) before
      // treating the payment as failed.
      try {
        final status = await _orderRepo.getCheckoutStatus(
          session.razorpayOrderId,
          reconcile: true,
        );
        final statusText = (status['status'] ?? '').toString().toLowerCase();
        final confirmed = (status['verified'] == true ||
                status['paymentStatus'] == 'captured' ||
                statusText == 'success') &&
            (status['isBooked'] == true ||
                (status['orderId']?.toString().isNotEmpty ?? false));
        if (confirmed) {
          paymentStage.value = CheckoutPaymentStage.success;
          paymentStatusMessage.value =
              'Payment verified and your order is booked.';
          return;
        }
      } catch (_) {}

      _setFailure(CheckoutPaymentStage.verificationPending, message);
    } finally {
      _verificationInProgress = false;
    }
  }

  // --------------------------------------------------
  // Dialog actions: Retry / Cancel / Continue
  // --------------------------------------------------

  Future<void> retryPayment() async {
    final stage = paymentStage.value;
    if (stage == CheckoutPaymentStage.creatingOrder ||
        stage == CheckoutPaymentStage.openingCheckout ||
        stage == CheckoutPaymentStage.processingPayment ||
        stage == CheckoutPaymentStage.verifying) {
      return;
    }

    paymentFailureMessage.value = '';

    final verification = _pendingVerification;
    if (verification != null &&
        (stage == CheckoutPaymentStage.verificationPending ||
            stage == CheckoutPaymentStage.networkError)) {
      await _verifyOrderPayment(
        razorpayOrderId: verification.razorpayOrderId,
        razorpayPaymentId: verification.razorpayPaymentId,
        razorpaySignature: verification.razorpaySignature,
      );
      return;
    }

    // Reuse the same internal order and Razorpay order. No new order.
    if (_pendingSession != null) {
      _pendingVerification = null;
      await _openPendingSession();
      return;
    }

    await _beginRazorpayCheckout();
  }

  Future<void> cancelPayment() async {
    _closePaymentDialog();
    _pendingSession = null;
    _pendingVerification = null;
    _idempotencyKey = null;
    _resetPaymentState();
  }

  void finishPaymentAndNavigate() {
    if (paymentStage.value != CheckoutPaymentStage.success) return;
    _closePaymentDialog();
    unawaited(_finishVerifiedOrder());
  }

  Future<void> _finishVerifiedOrder() async {
    _savePendingRazorpayOrderId(null);
    await _cartController.loadCart();
    _idempotencyKey = null;
    _resetPaymentState();
    Get.offNamed(AppRoutes.orderSuccess);
  }

  void _setFailure(CheckoutPaymentStage stage, String message) {
    paymentStage.value = stage;
    paymentFailureMessage.value = message;
    paymentStatusMessage.value = message;
  }

  void _resetPaymentState() {
    _reconcileTimer?.cancel();
    _reconcileTimer = null;
    isProcessing.value = false;
    _paymentAttemptActive = false;
    _pendingSession = null;
    _pendingVerification = null;
    paymentStage.value = CheckoutPaymentStage.idle;
    paymentStatusMessage.value = '';
    paymentFailureMessage.value = '';
  }

  // --------------------------------------------------
  // Lifecycle recovery for a lost native checkout callback
  // --------------------------------------------------

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) return;
    if (!_isRazorpayNativeSupported) return;
    if (paymentStage.value != CheckoutPaymentStage.processingPayment) return;
    if (_pendingSession == null) return;

    _reconcileTimer?.cancel();
    _reconcileTimer = Timer(const Duration(milliseconds: 900), () {
      if (!isClosed &&
          paymentStage.value == CheckoutPaymentStage.processingPayment) {
        unawaited(_reconcilePendingNativePayment());
      }
    });
  }

  Future<void> _reconcilePendingNativePayment() async {
    final session = _pendingSession;
    if (session == null || _verificationInProgress) return;

    try {
      final status = await _orderRepo.getCheckoutStatus(
        session.razorpayOrderId,
        reconcile: true,
      );
      final statusText = (status['status'] ?? '').toString().toLowerCase();
      final paymentStatus =
          (status['paymentStatus'] ?? '').toString().toLowerCase();
      final confirmed = (status['verified'] == true ||
              paymentStatus == 'captured' ||
              paymentStatus == 'paid' ||
              statusText == 'success') &&
          (status['isBooked'] == true ||
              (status['orderId']?.toString().isNotEmpty ?? false));

      if (confirmed) {
        paymentStage.value = CheckoutPaymentStage.success;
        paymentStatusMessage.value =
            'Payment verified and your order is booked.';
        paymentFailureMessage.value = '';
        return;
      }

      if (paymentStage.value != CheckoutPaymentStage.processingPayment) return;

      if (statusText == 'failed' || paymentStatus == 'failed') {
        _setFailure(
          CheckoutPaymentStage.failed,
          'Payment failed. Please try again.',
        );
        return;
      }
      if (statusText == 'cancelled' || paymentStatus == 'cancelled') {
        _setFailure(
          CheckoutPaymentStage.cancelled,
          'Payment was cancelled.',
        );
        return;
      }

      _setFailure(
        CheckoutPaymentStage.verificationPending,
        'Payment was not confirmed by the server yet. Tap Retry Verification to check again.',
      );
    } catch (_) {
      if (paymentStage.value == CheckoutPaymentStage.processingPayment) {
        _setFailure(
          CheckoutPaymentStage.verificationPending,
          'Could not confirm the payment status. Tap Retry Verification to check again.',
        );
      }
    }
  }

  // --------------------------------------------------
  // Native callback handlers
  // --------------------------------------------------

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    _handlePaymentResult(
      orderId: response.orderId ?? '',
      paymentId: response.paymentId ?? '',
      signature: response.signature ?? '',
    );
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    final cancelled = response.code == Razorpay.PAYMENT_CANCELLED;
    final message = (response.message ?? '').trim();
    _setFailure(
      cancelled
          ? CheckoutPaymentStage.cancelled
          : CheckoutPaymentStage.failed,
      message.isNotEmpty
          ? message
          : (cancelled
              ? 'Payment was cancelled.'
              : 'Payment failed. Please try again.'),
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    // External wallet selection callback.
  }

  // --------------------------------------------------
  // Desktop checkout (Windows / macOS / Linux)
  // --------------------------------------------------

  Future<void> _startDesktopCheckout() async {
    _pendingVerification = null;
    try {
      _idempotencyKey ??= _newIdempotencyKey();
      final session = await _orderRepo.createOrderPaymentSession(
        addressId: selectedAddress.value!.id!,
        paymentMethod: paymentMethod.value,
        couponCode: couponApplied.value ? couponCodeC.text.trim() : null,
        reservationId: couponApplied.value ? _couponReservationId : null,
        usePromoWallet: usePromoWallet.value,
        idempotencyKey: _idempotencyKey,
      );

      final parsed = _parseSession(session);
      _pendingSession = parsed;
      _savePendingRazorpayOrderId(parsed.razorpayOrderId);

      final ctx = Get.context;
      if (parsed.checkoutUrl.isEmpty || ctx == null || !ctx.mounted) {
        throw Exception('Unable to open desktop checkout.');
      }

      final result = await showDesktopPaymentDialog(
        context: ctx,
        checkoutUrl: parsed.checkoutUrl,
        razorpayOrderId: parsed.razorpayOrderId,
        amountPaise: parsed.amountPaise,
        title: 'Razorpay Order Payment',
        checkStatus: ({required bool reconcile}) => _orderRepo
            .getCheckoutStatus(parsed.razorpayOrderId, reconcile: reconcile),
      );

      if (result == null) {
        _resetPaymentState();
        return;
      }

      if (result.verified) {
        final payload = result.payload ?? const <String, dynamic>{};
        final paymentId = payload['razorpayPaymentId']?.toString() ?? '';
        final signature = payload['razorpaySignature']?.toString() ?? '';
        final responseOrderId =
            payload['razorpayOrderId']?.toString() ?? parsed.razorpayOrderId;

        if (paymentId.isNotEmpty && signature.isNotEmpty) {
          await _orderRepo.verifyOrderPayment(
            orderId: parsed.orderId.isNotEmpty ? parsed.orderId : null,
            razorpayOrderId: responseOrderId,
            razorpayPaymentId: paymentId,
            razorpaySignature: signature,
          );
        } else {
          final status = await _orderRepo.getCheckoutStatus(
            parsed.razorpayOrderId,
            reconcile: true,
          );
          final confirmed = (status['verified'] == true ||
                  status['paymentStatus'] == 'captured' ||
                  status['status'] == 'success') &&
              (status['isBooked'] == true ||
                  (status['orderId']?.toString().isNotEmpty ?? false));
          if (!confirmed) {
            throw Exception('Payment is not confirmed by the server.');
          }
        }
        await _finishVerifiedOrder();
      } else if (result.retryRequested) {
        _resetPaymentState();
        await placeOrder();
      } else {
        _resetPaymentState();
        showSafeSnackbar(
          result.status == 'cancelled' ? 'Payment Cancelled' : 'Payment Failed',
          result.failureReason ?? 'Payment was not completed.',
        );
      }
    } catch (e) {
      _resetPaymentState();
      showSafeSnackbar(
        'Payment Status',
        _serverMessage(
          e,
          'Unable to confirm payment. Check order status before retrying.',
        ),
      );
    }
  }

  // --------------------------------------------------
  // Non-Razorpay Orders
  // --------------------------------------------------

  Future<void> _createOrder() async {
    try {
      _idempotencyKey ??= _newIdempotencyKey();
      await _orderRepo.createOrder(
        addressId: selectedAddress.value!.id!,
        paymentMethod: paymentMethod.value,
        couponCode:
        couponApplied.value ? couponCodeC.text.trim() : null,
        reservationId:
        couponApplied.value ? _couponReservationId : null,
        usePromoWallet: usePromoWallet.value,
        idempotencyKey: _idempotencyKey,
      );

      await _cartController.loadCart();

      isProcessing.value = false;

      Get.offNamed(AppRoutes.orderSuccess);
    } catch (e) {
      isProcessing.value = false;

      showSafeSnackbar(
        'Error',
        _serverMessage(e, 'Failed to create order'),
      );
    }
  }

  // --------------------------------------------------
  // Cleanup
  // --------------------------------------------------

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _reconcileTimer?.cancel();
    _nativeSuccessSub?.cancel();
    _nativeErrorSub?.cancel();
    _nativeWalletSub?.cancel();
    couponCodeC.dispose();

    super.onClose();
  }
}
