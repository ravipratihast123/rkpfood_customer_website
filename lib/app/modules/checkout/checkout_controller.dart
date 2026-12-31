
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
import '../../services/checkout_tab.dart';
import '../../core/constants/api_constants.dart';
import '../../routes/app_routes.dart';
import '../../widgets/desktop_payment_dialog.dart';
import '../cart/cart_controller.dart';

class CheckoutController extends GetxController {
  final AddressRepository _addressRepo = AddressRepository();
  final OrderRepository _orderRepo = OrderRepository();
  final ApiClient _api = Get.find<ApiClient>();

  Razorpay? _razorpay;
  late CartController _cartController;

  bool get _isRazorpaySupported =>
      !kIsWeb &&
          (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS);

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

  String? _pendingRazorpayOrderId;
  String? _pendingOrderId;

  bool _verificationInProgress = false;
  bool _desktopCheckoutOpen = false;
  Object? _pendingCheckoutTab;

  @override
  void onInit() {
    super.onInit();

    _cartController = Get.find<CartController>();

    if (_isRazorpaySupported) {
      _razorpay = Razorpay();

      _razorpay!.on(
        Razorpay.EVENT_PAYMENT_SUCCESS,
        _handlePaymentSuccess,
      );

      _razorpay!.on(
        Razorpay.EVENT_PAYMENT_ERROR,
        _handlePaymentError,
      );

      _razorpay!.on(
        Razorpay.EVENT_EXTERNAL_WALLET,
        _handleExternalWallet,
      );
    }

    loadAddresses();
    fetchWalletBalance();
    fetchAvailableCoupons();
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
    }

    return fallback;
  }

  // --------------------------------------------------
  // Place Order
  // --------------------------------------------------

  Future<void> placeOrder() async {
    if (isProcessing.value) return;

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

    try {
      if (paymentMethod.value == 'razorpay') {
        // Open a blank tab inside the tap so the browser does not block
        // the Razorpay tab that opens after the network call.
        if (kIsWeb) {
          _pendingCheckoutTab = preopenCheckoutTab();
        }

        final session =
        await _orderRepo.createOrderPaymentSession(
          addressId: selectedAddress.value!.id!,
          paymentMethod: paymentMethod.value,
          couponCode:
          couponApplied.value ? couponCodeC.text.trim() : null,
          reservationId:
          couponApplied.value ? _couponReservationId : null,
          usePromoWallet: usePromoWallet.value,
        );

        final orderMap = session['order'] is Map
            ? Map<String, dynamic>.from(session['order'] as Map)
            : <String, dynamic>{};

        final createdOrderId =
        (orderMap['_id'] ??
            orderMap['id'] ??
            session['orderId'])
            ?.toString();

        // Use the explicit Razorpay Order ID field only.
        final razorpayOrderId =
        session['razorpayOrderId']?.toString();

        final keyId =
            (session['keyId'] ?? session['key'])?.toString() ?? '';

        final checkoutUrl =
            session['checkoutUrl']?.toString().trim() ?? '';

        final amount = session['amount'];

        if (createdOrderId == null ||
            createdOrderId.isEmpty) {
          throw Exception('Missing application order ID');
        }

        if (razorpayOrderId == null ||
            razorpayOrderId.isEmpty) {
          throw Exception('Missing Razorpay Order ID');
        }

        if (amount is! num || amount <= 0) {
          throw Exception('Invalid payment amount');
        }

        if (keyId.isEmpty) {
          throw Exception('Payment gateway configuration unavailable');
        }

        if (!_isRazorpaySupported && checkoutUrl.isEmpty) {
          throw Exception('Desktop checkout URL is missing');
        }

        _pendingOrderId = createdOrderId;
        _pendingRazorpayOrderId = razorpayOrderId;

        await _openRazorpay(
          razorpayOrderId,
          amount,
          keyId: keyId,
          checkoutUrl: checkoutUrl,
        );
      } else {
        await _createOrder();
      }
    } catch (e) {
      isProcessing.value = false;
      closeCheckoutTab(_pendingCheckoutTab);
      _pendingCheckoutTab = null;

      showSafeSnackbar(
        'Error',
        _serverMessage(e, 'Failed to process order'),
      );
    }
  }

  // --------------------------------------------------
  // Open Razorpay Checkout
  // --------------------------------------------------

  Future<void> _openRazorpay(
      String orderId,
      dynamic amount, {
        String keyId = '',
        String checkoutUrl = '',
      }) async {
    if (_razorpay == null) {
      final ctx = Get.context;

      if (checkoutUrl.isEmpty ||
          ctx == null ||
          !ctx.mounted) {
        isProcessing.value = false;
        closeCheckoutTab(_pendingCheckoutTab);
        _pendingCheckoutTab = null;

        showSafeSnackbar(
          'Checkout Unavailable',
          'Unable to open desktop checkout.',
        );
        return;
      }

      if (_desktopCheckoutOpen) {
        closeCheckoutTab(_pendingCheckoutTab);
        _pendingCheckoutTab = null;
        return;
      }

      _desktopCheckoutOpen = true;

      Object? webTab = _pendingCheckoutTab;
      _pendingCheckoutTab = null;

      Future<bool> openWebCheckoutTab(Uri uri) async {
        final tab = webTab;
        webTab = null;
        return navigateCheckoutTab(tab, uri.toString());
      }

      try {
        final result = await showDesktopPaymentDialog(
          context: ctx,
          checkoutUrl: checkoutUrl,
          razorpayOrderId: orderId,
          amountPaise: amount.toInt(),
          title: 'Razorpay Order Payment',
          openCheckout: kIsWeb ? openWebCheckoutTab : null,
          checkStatus: ({required bool reconcile}) =>
              _orderRepo.getCheckoutStatus(
                orderId,
                reconcile: reconcile,
              ),
        );

        if (result == null) {
          isProcessing.value = false;
          return;
        }

        if (result.verified) {
          final payload =
              result.payload ?? const <String, dynamic>{};

          final paymentId =
              payload['razorpayPaymentId']?.toString() ?? '';

          final signature =
              payload['razorpaySignature']?.toString() ?? '';

          final responseOrderId =
              payload['razorpayOrderId']?.toString() ?? orderId;

          if (paymentId.isNotEmpty &&
              signature.isNotEmpty) {
            await _verifyOrderPayment(
              razorpayOrderId: responseOrderId,
              razorpayPaymentId: paymentId,
              razorpaySignature: signature,
            );
          } else {
            // Do not assume success from dialog state alone.
            // Backend status must independently confirm captured payment.
            final status = await _orderRepo.getCheckoutStatus(
              orderId,
              reconcile: true,
            );

            final confirmed =
                status['verified'] == true ||
                    status['paymentStatus'] == 'captured';

            if (!confirmed) {
              throw Exception(
                'Payment is not confirmed by the server.',
              );
            }

            await _finishVerifiedOrder();
          }
        } else if (result.retryRequested) {
          isProcessing.value = false;
          await placeOrder();
        } else {
          isProcessing.value = false;

          showSafeSnackbar(
            result.status == 'cancelled'
                ? 'Payment Cancelled'
                : 'Payment Failed',
            result.failureReason ?? 'Payment was not completed.',
          );
        }
      } catch (e) {
        isProcessing.value = false;

        showSafeSnackbar(
          'Payment Status',
          _serverMessage(
            e,
            'Unable to confirm payment. Check order status before retrying.',
          ),
        );
      } finally {
        closeCheckoutTab(webTab);
        _desktopCheckoutOpen = false;
      }

      return;
    }

    if (keyId.isEmpty) {
      isProcessing.value = false;

      showSafeSnackbar(
        'Error',
        'Payment gateway configuration unavailable',
      );
      return;
    }

    final options = {
      'key': keyId,
      'amount': (amount as num).toInt(),
      'currency': 'INR',
      'name': 'R.K.P Food Industries Pvt Ltd',
      'description': 'Order Payment',
      'order_id': orderId,
      'theme': {
        'color': '#00804A',
      },
      'retry': {
        'enabled': true,
        'max_count': 2,
      },
    };

    try {
      _razorpay!.open(options);
    } catch (e) {
      isProcessing.value = false;

      showSafeSnackbar(
        'Checkout Error',
        'Unable to open Razorpay checkout.',
      );
    }
  }

  // --------------------------------------------------
  // Payment Success
  // --------------------------------------------------

  void _handlePaymentSuccess(
      PaymentSuccessResponse response,
      ) async {
    final paymentId = response.paymentId ?? '';
    final orderId = response.orderId ?? '';
    final signature = response.signature ?? '';

    if (paymentId.isEmpty ||
        orderId.isEmpty ||
        signature.isEmpty) {
      isProcessing.value = false;

      showSafeSnackbar(
        'Payment Verification Pending',
        'Payment details are incomplete. Please check order status.',
      );
      return;
    }

    if (orderId != _pendingRazorpayOrderId) {
      isProcessing.value = false;

      showSafeSnackbar(
        'Verification Error',
        'Payment order does not match.',
      );
      return;
    }

    await _verifyOrderPayment(
      razorpayOrderId: orderId,
      razorpayPaymentId: paymentId,
      razorpaySignature: signature,
    );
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

    if (razorpayOrderId.isEmpty ||
        razorpayPaymentId.isEmpty ||
        razorpaySignature.isEmpty) {
      showSafeSnackbar(
        'Verification Error',
        'Payment verification details are incomplete.',
      );
      return;
    }

    if (razorpayOrderId != _pendingRazorpayOrderId) {
      showSafeSnackbar(
        'Verification Error',
        'Invalid Razorpay order reference.',
      );
      return;
    }

    final orderId = _pendingOrderId;

    if (orderId == null || orderId.isEmpty) {
      showSafeSnackbar(
        'Verification Error',
        'Missing application order reference.',
      );
      return;
    }

    _verificationInProgress = true;

    try {
      await _orderRepo.verifyOrderPayment(
        orderId: orderId,
        razorpayOrderId: razorpayOrderId,
        razorpayPaymentId: razorpayPaymentId,
        razorpaySignature: razorpaySignature,
      );

      await _finishVerifiedOrder();
    } catch (e) {
      isProcessing.value = false;

      showSafeSnackbar(
        'Payment Verification',
        _serverMessage(
          e,
          'Payment verification failed. Check payment status before retrying.',
        ),
      );
    } finally {
      _verificationInProgress = false;
    }
  }

  Future<void> _finishVerifiedOrder() async {
    await _cartController.loadCart();

    isProcessing.value = false;

    _pendingOrderId = null;
    _pendingRazorpayOrderId = null;

    Get.offNamed(AppRoutes.orderSuccess);
  }

  // --------------------------------------------------
  // Payment Failure
  // --------------------------------------------------

  void _handlePaymentError(
      PaymentFailureResponse response,
      ) {
    isProcessing.value = false;

    showSafeSnackbar(
      'Payment Failed',
      response.message ?? 'Payment was not completed.',
    );
  }

  void _handleExternalWallet(
      ExternalWalletResponse response,
      ) {
    // External wallet selection callback.
  }

  // --------------------------------------------------
  // Non-Razorpay Orders
  // --------------------------------------------------

  Future<void> _createOrder() async {
    try {
      await _orderRepo.createOrder(
        addressId: selectedAddress.value!.id!,
        paymentMethod: paymentMethod.value,
        couponCode:
        couponApplied.value ? couponCodeC.text.trim() : null,
        reservationId:
        couponApplied.value ? _couponReservationId : null,
        usePromoWallet: usePromoWallet.value,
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
    _razorpay?.clear();
    couponCodeC.dispose();

    super.onClose();
  }
}
