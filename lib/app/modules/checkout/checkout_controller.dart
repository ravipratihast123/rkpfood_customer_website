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
  final RxList<Map<String, dynamic>> availableCoupons = <Map<String, dynamic>>[].obs;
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

  @override
  void onInit() {
    super.onInit();
    _cartController = Get.find<CartController>();
    if (_isRazorpaySupported) {
      _razorpay = Razorpay();
      _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
      _razorpay!.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
      _razorpay!.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
    }
    loadAddresses();
    fetchWalletBalance();
    fetchAvailableCoupons();
  }

  Future<void> fetchWalletBalance() async {
    try {
      final res = await _api.get(ApiConstants.walletBalance);
      final data = Map<String, dynamic>.from(res.data['data'] ?? res.data);
      walletBalancePaise.value =
          (data['mainBalancePaise'] as num?)?.toInt() ?? 0;
      promoWalletBalancePaise.value =
          (data['promotionalBalancePaise'] as num?)?.toInt() ?? 0;
      final policy = data['policy'] as Map?;
      if (policy != null && policy['promotionalMaxSharePercent'] is num) {
        promoMaxSharePercent.value =
            (policy['promotionalMaxSharePercent'] as num).toInt();
      }
    } catch (_) {}
  }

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
        list.whereType<Map>().map((e) => Map<String, dynamic>.from(e)).toList(),
      );
      final eligible = availableCoupons.where((c) => c['eligible'] == true).toList();
      final current = selectedCouponCode.value;
      final stillValid = eligible
          .any((c) => c['code']?.toString() == current);
      if (!stillValid) {
        final rec = eligible.firstWhereOrNull((c) => c['recommended'] == true) ??
            eligible.firstOrNull;
        selectedCouponCode.value = rec?['code']?.toString() ?? '';
      }
    } catch (_) {} finally {
      isLoadingCoupons.value = false;
    }
  }

  int get usablePromoPaise {
    if (!usePromoWallet.value || promoWalletBalancePaise.value <= 0) return 0;
    final cap = ((finalTotal * promoMaxSharePercent.value) / 100).floor();
    return promoWalletBalancePaise.value < cap
        ? promoWalletBalancePaise.value
        : cap;
  }

  int get totalUsableForThisOrderPaise =>
      walletBalancePaise.value + usablePromoPaise;

  String _serverMessage(Object e, String fallback) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
    }
    return fallback;
  }

  Future<void> loadAddresses() async {
    isLoading.value = true;
    try {
      addresses.value = await _addressRepo.getAddresses();
      final defaultAddr = addresses.firstWhereOrNull((a) => a.isDefault);
      selectedAddress.value = defaultAddr ?? addresses.firstOrNull;
    } catch (_) {} finally {
      isLoading.value = false;
    }
  }

  void selectAddress(AddressModel address) {
    selectedAddress.value = address;
  }

  Future<void> applyCoupon({String? overrideCode}) async {
    final code = (overrideCode ?? couponCodeC.text).trim().toUpperCase();
    if (code.isEmpty) return;
    couponCodeC.text = code;
    couponError.value = '';
    try {
      final cartItems = (_cartController.cart.value?.items ?? [])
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
        final rawDiscount = (data['discount'] as num?)?.toDouble() ?? 0.0;
        couponDiscount.value = rawDiscount / 100.0;
        _couponReservationId = data['reservationId']?.toString();
        selectedCouponCode.value = code;
        couponApplied.value = true;
        showSafeSnackbar('Applied', 'Coupon $code applied');
      }
    } catch (e) {
      final msg = _serverMessage(e, 'Coupon code is invalid or expired');
      couponError.value = msg;
      showSafeSnackbar('Coupon Not Eligible', msg);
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
    fetchAvailableCoupons();
  }

  int get cartTotal => _cartController.cart.value?.totalAmount ?? 0;
  double get shippingCharge => cartTotal >= 50000 ? 0 : 4900;
  double get finalTotal =>
      (cartTotal - (couponDiscount.value * 100) + shippingCharge)
          .clamp(0, double.infinity)
          .toDouble();

  Future<void> placeOrder() async {
    if (selectedAddress.value == null) {
      showSafeSnackbar('Error', 'Please select a delivery address');
      return;
    }
    if (paymentMethod.value == 'wallet' &&
        totalUsableForThisOrderPaise < finalTotal.round()) {
      showSafeSnackbar(
          'Insufficient Balance', 'Add money to your wallet to pay with wallet.');
      return;
    }
    isProcessing.value = true;
    try {
      if (paymentMethod.value == 'razorpay') {
        // Create the order first so the server calculates the exact payable
        // amount and the Razorpay order matches it.
        final session = await _orderRepo.createOrderPaymentSession(
          addressId: selectedAddress.value!.id!,
          paymentMethod: paymentMethod.value,
          couponCode: couponApplied.value ? couponCodeC.text.trim() : null,
          reservationId: couponApplied.value ? _couponReservationId : null,
          usePromoWallet: usePromoWallet.value,
        );
        final orderMap = session['order'] is Map
            ? Map<String, dynamic>.from(session['order'] as Map)
            : const <String, dynamic>{};
        final createdOrderId =
            (orderMap['_id'] ?? orderMap['id'] ?? session['orderId'])
                ?.toString();
        final resolvedOrderId =
            (session['razorpayOrderId'] ?? session['id'])?.toString();
        final resolvedKeyId =
            (session['keyId'] ?? session['key'])?.toString() ?? '';
        final checkoutUrl = session['checkoutUrl']?.toString() ?? '';
        if (resolvedOrderId == null || resolvedOrderId.isEmpty) {
          throw Exception('Missing payment order ID');
        }
        _pendingOrderId = createdOrderId;
        _pendingRazorpayOrderId = resolvedOrderId;
        await _openRazorpay(
          resolvedOrderId,
          session['amount'] ?? orderMap['total'] ?? finalTotal.toInt(),
          keyId: resolvedKeyId,
          checkoutUrl: checkoutUrl,
        );
      } else {
        await _createOrder();
      }
    } catch (e) {
      isProcessing.value = false;
      showSafeSnackbar('Error', _serverMessage(e, 'Failed to process order'));
    }
  }

  Future<void> _openRazorpay(
    String orderId,
    dynamic amount, {
    String keyId = '',
    String checkoutUrl = '',
  }) async {
    if (_razorpay == null) {
      final ctx = Get.context;
      if (checkoutUrl.isEmpty || ctx == null || !ctx.mounted) {
        isProcessing.value = false;
        showSafeSnackbar(
          'Checkout Unavailable',
          'Unable to open desktop checkout URL. Please try again.',
        );
        return;
      }

      final result = await showDesktopPaymentDialog(
        context: ctx,
        checkoutUrl: checkoutUrl,
        razorpayOrderId: orderId,
        amountPaise: (amount as num?) ?? finalTotal.toInt(),
        title: 'Razorpay Order Payment',
        checkStatus: ({required bool reconcile}) =>
            _orderRepo.getCheckoutStatus(orderId, reconcile: reconcile),
      );

      if (result == null) {
        isProcessing.value = false;
        return;
      }

      if (result.verified) {
        final payload = result.payload ?? const <String, dynamic>{};
        final paymentId = payload['razorpayPaymentId']?.toString();
        final signature = payload['razorpaySignature']?.toString();
        if (paymentId != null &&
            paymentId.isNotEmpty &&
            signature != null &&
            signature.isNotEmpty) {
          await _verifyOrderPayment(
            razorpayOrderId: payload['razorpayOrderId']?.toString() ?? orderId,
            razorpayPaymentId: paymentId,
            razorpaySignature: signature,
          );
        } else {
          // Hosted checkout already confirmed the order on the server.
          await _cartController.loadCart();
          isProcessing.value = false;
          Get.offNamed(AppRoutes.orderSuccess);
        }
      } else if (result.retryRequested) {
        isProcessing.value = false;
        await placeOrder();
      } else {
        isProcessing.value = false;
        showSafeSnackbar(
          result.status == 'cancelled' ? 'Payment Cancelled' : 'Payment Failed',
          result.failureReason ?? 'Payment was not completed.',
        );
      }
      return;
    }
    if (keyId.isEmpty) {
      isProcessing.value = false;
      showSafeSnackbar('Error', 'Payment gateway configuration unavailable');
      return;
    }
    var options = {
      'key': keyId,
      'amount': amount,
      'name': 'ShopEase',
      'description': 'Order Payment',
      'order_id': orderId,
      'prefill': {'contact': '', 'email': ''},
      'theme': {'color': '#6C63FF'},
    };
    _razorpay!.open(options);
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    await _verifyOrderPayment(
      razorpayOrderId: response.orderId ?? _pendingRazorpayOrderId ?? '',
      razorpayPaymentId: response.paymentId ?? '',
      razorpaySignature: response.signature ?? '',
    );
  }

  Future<void> _verifyOrderPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    try {
      final orderId = _pendingOrderId;
      if (orderId == null || orderId.isEmpty) {
        throw Exception('Missing order reference for payment verification');
      }
      await _orderRepo.verifyOrderPayment(
        orderId: orderId,
        razorpayOrderId: razorpayOrderId,
        razorpayPaymentId: razorpayPaymentId,
        razorpaySignature: razorpaySignature,
      );
      await _cartController.loadCart();
      isProcessing.value = false;
      Get.offNamed(AppRoutes.orderSuccess);
    } catch (e) {
      isProcessing.value = false;
      showSafeSnackbar('Error', _serverMessage(e, 'Payment verification failed'));
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    isProcessing.value = false;
    showSafeSnackbar(
        'Payment Failed', response.message ?? 'Payment was cancelled');
  }

  void _handleExternalWallet(ExternalWalletResponse response) {}

  Future<void> _createOrder() async {
    try {
      await _orderRepo.createOrder(
        addressId: selectedAddress.value!.id!,
        paymentMethod: paymentMethod.value,
        couponCode: couponApplied.value ? couponCodeC.text.trim() : null,
        reservationId: couponApplied.value ? _couponReservationId : null,
        usePromoWallet: usePromoWallet.value,
      );
      await _cartController.loadCart();
      isProcessing.value = false;
      Get.offNamed(AppRoutes.orderSuccess);
    } catch (e) {
      isProcessing.value = false;
      showSafeSnackbar('Error', _serverMessage(e, 'Failed to create order'));
    }
  }

  @override
  void onClose() {
    _razorpay?.clear();
    couponCodeC.dispose();
    super.onClose();
  }
}
