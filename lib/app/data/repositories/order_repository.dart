import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:get/get.dart';
import '../../services/api_client.dart';
import '../../core/constants/api_constants.dart';
import '../models/order_model.dart';

class OrderRepository {
  final ApiClient _api = Get.find<ApiClient>();

  Future<Map<String, dynamic>> getOrders({int page = 1, int limit = 20, String? status}) async {
    final params = <String, dynamic>{'page': page, 'limit': limit};
    if (status != null) params['status'] = status;
    final response = await _api.get(ApiConstants.orders, queryParameters: params);
    final orders = (response.data['data'] as List?)?.map((e) => OrderModel.fromJson(e)).toList() ?? [];
    return {'orders': orders, 'pagination': response.data['pagination']};
  }

  Future<OrderModel> getOrderById(String id) async {
    final response = await _api.get('${ApiConstants.orders}/$id');
    return OrderModel.fromJson(response.data['data']);
  }

  Future<OrderModel> createOrder({
    required String addressId,
    required String paymentMethod,
    String? couponCode,
    String? reservationId,
    bool usePromoWallet = true,
    String? razorpayOrderId,
    String? razorpayPaymentId,
    String? razorpaySignature,
    String? idempotencyKey,
  }) async {
    final data = <String, dynamic>{
      'addressId': addressId,
      'paymentMethod': paymentMethod,
      'usePromoWallet': usePromoWallet,
    };
    if (couponCode != null) data['couponCode'] = couponCode;
    if (reservationId != null && reservationId.isNotEmpty) {
      data['reservationId'] = reservationId;
    }
    if (razorpayOrderId != null) data['razorpayOrderId'] = razorpayOrderId;
    if (razorpayPaymentId != null) data['razorpayPaymentId'] = razorpayPaymentId;
    if (razorpaySignature != null) data['razorpaySignature'] = razorpaySignature;
    if (idempotencyKey != null && idempotencyKey.isNotEmpty) data['idempotencyKey'] = idempotencyKey;

    final response = await _api.post(ApiConstants.orders, data: data);
    return OrderModel.fromJson(response.data['data']);
  }

  Future<OrderModel> cancelOrder(String orderId, {String? reason}) async {
    final response = await _api.post('${ApiConstants.orders}/$orderId/cancel', data: {'reason': reason});
    return OrderModel.fromJson(response.data['data']);
  }

  Future<Map<String, dynamic>> createPaymentOrder(int amount) async {
    final response = await _api.post(ApiConstants.createPaymentOrder, data: {'amount': amount});
    return response.data['data'];
  }

  /// Creates the order on the server and returns the server-calculated
  /// Razorpay payment session for it (amount, order id, key, checkout URL).
  Future<Map<String, dynamic>> createOrderPaymentSession({
    required String addressId,
    required String paymentMethod,
    String? couponCode,
    String? reservationId,
    bool usePromoWallet = true,
    String? idempotencyKey,
  }) async {
    final data = <String, dynamic>{
      'addressId': addressId,
      'paymentMethod': paymentMethod,
      'usePromoWallet': usePromoWallet,
    };
    if (couponCode != null) data['couponCode'] = couponCode;
    if (reservationId != null && reservationId.isNotEmpty) {
      data['reservationId'] = reservationId;
    }
    if (idempotencyKey != null && idempotencyKey.isNotEmpty) {
      data['idempotencyKey'] = idempotencyKey;
    }
    final response = await _api.post(ApiConstants.orders, data: data);
    final payload = response.data['data'];
    return payload is Map
        ? Map<String, dynamic>.from(payload)
        : <String, dynamic>{};
  }

  Future<Map<String, dynamic>> verifyOrderPayment({
    String? orderId,
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final data = <String, dynamic>{
      'razorpayOrderId': razorpayOrderId,
      'razorpayPaymentId': razorpayPaymentId,
      'razorpaySignature': razorpaySignature,
    };
    if (orderId != null && orderId.isNotEmpty) {
      data['orderId'] = orderId;
    }
    final response = await _api.post(ApiConstants.verifyOrderPayment, data: data);
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> verifyPayment({
    required String razorpayOrderId,
    required String razorpayPaymentId,
    required String razorpaySignature,
  }) async {
    final response = await _api.post(ApiConstants.verifyPayment, data: {
      'razorpayOrderId': razorpayOrderId,
      'razorpayPaymentId': razorpayPaymentId,
      'razorpaySignature': razorpaySignature,
    });
    return response.data;
  }

  Future<Map<String, dynamic>> getCheckoutStatus(
    String razorpayOrderId, {
    bool reconcile = false,
  }) async {
    final response = await _api.get(
      '${ApiConstants.checkoutStatus}/$razorpayOrderId',
      queryParameters: {'reconcile': reconcile ? 'true' : 'false'},
    );
    return Map<String, dynamic>.from(response.data['data'] as Map);
  }

  Future<List<Map<String, dynamic>>> getOrderInvoices(String orderId) async {
    final response = await _api.get(ApiConstants.orderInvoices(orderId));
    final list = response.data['data'] as List? ?? [];
    return list
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  Future<Uint8List> downloadInvoicePdfBytes(
    String invoiceId, {
    bool inline = false,
  }) async {
    final response = await _api.dio.get<List<int>>(
      ApiConstants.invoiceDownload(invoiceId),
      queryParameters: {if (inline) 'inline': '1'},
      options: Options(
        responseType: ResponseType.bytes,
        headers: {'Accept': 'application/pdf'},
      ),
    );
    final bytes = Uint8List.fromList(response.data ?? <int>[]);
    if (bytes.length < 5 ||
        String.fromCharCodes(bytes.sublist(0, 5)) != '%PDF-') {
      throw Exception('Received invalid PDF document from server');
    }
    return bytes;
  }
}
