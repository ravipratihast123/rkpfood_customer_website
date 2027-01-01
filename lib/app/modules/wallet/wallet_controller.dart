import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../../core/constants/api_constants.dart';
import '../../core/utils/safe_snackbar.dart';
import '../../services/api_client.dart';
import '../../services/razorpay_native_service.dart';
import '../../services/realtime_service.dart';
import '../../services/secure_storage_service.dart';
import '../../widgets/desktop_payment_dialog.dart';

class WalletController extends GetxController {
  final ApiClient _api = Get.find<ApiClient>();

  RazorpayNativeService? _native;
  StreamSubscription<PaymentSuccessResponse>? _nativeSuccessSub;
  StreamSubscription<PaymentFailureResponse>? _nativeErrorSub;
  bool get _isRazorpaySupported => !kIsWeb && (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
  String? _pendingOrderId;
  Worker? _realtimeWorker;

  final RxInt mainBalancePaise = 0.obs;
  final RxInt promoBalancePaise = 0.obs;
  final RxInt totalUsablePaise = 0.obs;
  final RxInt totalAddedPaise = 0.obs;
  final RxInt totalSpentPaise = 0.obs;
  final RxInt totalCashbackPaise = 0.obs;
  final RxInt totalRefundPaise = 0.obs;
  final RxInt pendingCashbackPaise = 0.obs;
  final RxInt creditedCashbackPaise = 0.obs;
  final RxInt expiredCashbackPaise = 0.obs;
  final RxInt reversedCashbackPaise = 0.obs;
  final RxInt expiringCashbackPaise = 0.obs;
  final RxInt couponSavingsPaise = 0.obs;
  final RxInt unscratchedCardsCount = 0.obs;
  final RxInt promoMaxSharePercent = 20.obs;
  final RxString ledgerFilter = 'all'.obs;
  final RxList<Map<String, dynamic>> transactions = <Map<String, dynamic>>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isRecharging = false.obs;

  @override
  void onInit() {
    super.onInit();
    if (_isRazorpaySupported) {
      _native = Get.isRegistered<RazorpayNativeService>()
          ? Get.find<RazorpayNativeService>()
          : Get.put(RazorpayNativeService(), permanent: true);
      _native!.ensureInitialized();
      _nativeSuccessSub = _native!.onSuccess.listen(_handlePaymentSuccess);
      _nativeErrorSub = _native!.onError.listen(_handlePaymentError);
    }
    if (Get.isRegistered<RealtimeService>()) {
      _realtimeWorker = ever<int>(Get.find<RealtimeService>().rewardRevision, (_) {
        refreshAll();
      });
    }
    refreshAll();
  }

  Future<void> refreshAll() async {
    await Future.wait([fetchBalance(), fetchTransactions()]);
  }

  Future<void> fetchBalance() async {
    try {
      final res = await _api.get(ApiConstants.walletBalance);
      final data = Map<String, dynamic>.from(res.data['data'] ?? res.data);
      mainBalancePaise.value = (data['mainBalancePaise'] as num?)?.toInt() ?? 0;
      promoBalancePaise.value = (data['promotionalBalancePaise'] as num?)?.toInt() ?? 0;
      totalUsablePaise.value = (data['totalUsableBalancePaise'] as num?)?.toInt() ??
          (mainBalancePaise.value + promoBalancePaise.value);
      totalAddedPaise.value = (data['totalAddedPaise'] as num?)?.toInt() ?? 0;
      totalSpentPaise.value = (data['totalSpentPaise'] as num?)?.toInt() ?? 0;
      totalCashbackPaise.value = (data['totalCashbackPaise'] as num?)?.toInt() ?? 0;
      totalRefundPaise.value = (data['totalRefundPaise'] as num?)?.toInt() ?? 0;
      pendingCashbackPaise.value = (data['pendingCashbackPaise'] as num?)?.toInt() ?? 0;
      creditedCashbackPaise.value = (data['creditedCashbackPaise'] as num?)?.toInt() ?? 0;
      expiredCashbackPaise.value = (data['expiredCashbackPaise'] as num?)?.toInt() ?? 0;
      reversedCashbackPaise.value = (data['reversedCashbackPaise'] as num?)?.toInt() ?? 0;
      expiringCashbackPaise.value = (data['expiringCashbackPaise'] as num?)?.toInt() ?? 0;
      couponSavingsPaise.value = (data['couponSavingsPaise'] as num?)?.toInt() ?? 0;
      unscratchedCardsCount.value = (data['unscratchedCardsCount'] as num?)?.toInt() ?? 0;
      final policy = data['policy'] as Map?;
      if (policy != null && policy['promotionalMaxSharePercent'] is num) {
        promoMaxSharePercent.value = (policy['promotionalMaxSharePercent'] as num).toInt();
      }
    } catch (e) {
      showSafeSnackbar('Error', 'Failed to load wallet balance');
    }
  }

  Future<void> fetchTransactions() async {
    try {
      final params = <String, dynamic>{'page': 1, 'limit': 40};
      if (ledgerFilter.value == 'main') params['walletType'] = 'main';
      if (ledgerFilter.value == 'promotional') params['walletType'] = 'promotional';
      if (ledgerFilter.value == 'cashback') params['type'] = 'cashback';
      final res = await _api.get(ApiConstants.walletTransactions, queryParameters: params);
      final data = res.data['data'] ?? res.data;
      final items = (data['items'] as List?) ?? [];
      transactions.assignAll(items.map((e) => Map<String, dynamic>.from(e as Map)).toList());
    } catch (e) {
      showSafeSnackbar('Error', 'Failed to load transactions');
    }
  }

  void setLedgerFilter(String filter) {
    ledgerFilter.value = filter;
    fetchTransactions();
  }

  Future<void> addMoney(int amountRupees) async {
    final amountPaise = amountRupees * 100;
    if (amountPaise < 10000 || amountPaise > 500000) {
      showSafeSnackbar('Error', 'Amount must be between ₹100 and ₹5000');
      return;
    }
    isRecharging.value = true;
    try {
      final orderRes = await _api.post(ApiConstants.walletRechargeOrder, data: {'amountPaise': amountPaise});
      final orderData = Map<String, dynamic>.from(orderRes.data['data'] ?? orderRes.data);
      final rzOrder = Map<String, dynamic>.from(orderData['razorpayOrder'] as Map);
      final orderId = rzOrder['id'].toString();
      final keyId = (orderData['keyId'] ?? '').toString();
      _pendingOrderId = orderId;
      await _openCheckout(orderId, amountPaise, keyId);
    } catch (e) {
      isRecharging.value = false;
      showSafeSnackbar('Error', 'Failed to create recharge order');
    }
  }

  Future<void> _openCheckout(String orderId, int amountPaise, String keyId) async {
    if (_native == null) {
      final token = (Get.isRegistered<SecureStorageService>()
              ? await Get.find<SecureStorageService>().getAccessToken()
              : null) ??
          '';
      final ctx = Get.context;
      if (ctx == null || !ctx.mounted) {
        isRecharging.value = false;
        return;
      }
      final checkoutUrl =
          '${ApiConstants.webBaseUrl}/wallet/checkout?orderId=${Uri.encodeComponent(orderId)}&keyId=${Uri.encodeComponent(keyId)}&amount=$amountPaise&token=${Uri.encodeComponent(token)}';
      final result = await showDesktopPaymentDialog(
        context: ctx,
        checkoutUrl: checkoutUrl,
        razorpayOrderId: orderId,
        amountPaise: amountPaise,
        title: 'Wallet Recharge',
        checkStatus: ({required bool reconcile}) async {
          try {
            final r = await _api.get(
              '/wallet/recharge/status/${Uri.encodeComponent(orderId)}',
              queryParameters: {'reconcile': reconcile ? 'true' : 'false'},
            );
            final data = (r.data['data'] ?? r.data) as Map;
            return {
              'verified': data['verified'] == true,
              'status': data['status'] ?? 'pending',
            };
          } catch (_) {
            return {'verified': false, 'status': 'pending'};
          }
        },
      );
      if (result != null && result.verified) {
        showSafeSnackbar('Success', 'Wallet recharged successfully');
        await refreshAll();
      } else if (result != null && result.status == 'cancelled') {
        showSafeSnackbar('Cancelled', 'Payment cancelled');
      } else if (result != null) {
        showSafeSnackbar('Pending', 'Payment not yet verified. Balance will update shortly.');
      }
      isRecharging.value = false;
      return;
    }
    if (keyId.isEmpty) {
      isRecharging.value = false;
      showSafeSnackbar('Error', 'Payment gateway unavailable');
      return;
    }
    final opened = _native!.open({
      'key': keyId,
      'amount': amountPaise,
      'name': 'Wallet Recharge',
      'description': 'Add money to wallet',
      'order_id': orderId,
      'prefill': {'name': '', 'email': '', 'contact': ''},
      'theme': {'color': '#1a237e'},
    });
    if (!opened) {
      isRecharging.value = false;
      showSafeSnackbar('Error', 'Unable to open Razorpay Checkout');
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) async {
    try {
      await _api.post(ApiConstants.walletRechargeVerify, data: {
        'razorpayOrderId': response.orderId ?? _pendingOrderId,
        'razorpayPaymentId': response.paymentId,
        'razorpaySignature': response.signature,
      });
      showSafeSnackbar('Success', 'Wallet recharged successfully');
      await refreshAll();
    } catch (e) {
      showSafeSnackbar('Error', 'Payment verification failed');
    } finally {
      isRecharging.value = false;
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    isRecharging.value = false;
    showSafeSnackbar('Payment Failed', response.message ?? 'Payment cancelled');
  }

  String formatRupees(int paise) => '₹${(paise / 100).toStringAsFixed(2)}';

  @override
  void onClose() {
    _realtimeWorker?.dispose();
    _nativeSuccessSub?.cancel();
    _nativeErrorSub?.cancel();
    super.onClose();
  }
}
