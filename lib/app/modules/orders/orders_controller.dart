import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/realtime_service.dart';
import '../../data/models/order_model.dart';
import '../../data/repositories/order_repository.dart';
import '../../core/constants/app_constants.dart';
import '../../routes/app_routes.dart';
import '../../services/invoice_file_saver.dart';

class OrdersController extends GetxController {
  final OrderRepository _orderRepo = OrderRepository();

  final RxList<OrderModel> orders = <OrderModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMore = true.obs;
  final RxString selectedStatus = ''.obs;
  final Rx<OrderModel?> orderDetail = Rx<OrderModel?>(null);
  final RxBool isLoadingDetail = true.obs;
  final RxList<Map<String, dynamic>> orderInvoices = <Map<String, dynamic>>[].obs;
  final RxBool isLoadingInvoices = false.obs;
  final RxString activeInvoiceActionId = ''.obs;
  final Map<String, String> _savedInvoicePaths = <String, String>{};
  Worker? _orderRealtimeWorker;

  int _page = 1;

  final List<String> statusFilters = [
    '',
    AppConstants.orderPending,
    AppConstants.orderConfirmed,
    AppConstants.orderProcessing,
    AppConstants.orderShipped,
    AppConstants.orderOutForDelivery,
    AppConstants.orderDelivered,
    AppConstants.orderCancelled,
  ];

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<RealtimeService>()) {
      _orderRealtimeWorker = ever<int>(
        Get.find<RealtimeService>().orderRevision,
        (_) => _handleRealtimeOrderUpdate(
          Get.find<RealtimeService>().lastOrderPayload.value,
        ),
      );
    }
    loadOrders();
  }

  @override
  void onClose() {
    _orderRealtimeWorker?.dispose();
    super.onClose();
  }

  void _handleRealtimeOrderUpdate(Map<String, dynamic> payload) {
    final orderId = (payload['orderId'] ?? payload['_id'] ?? payload['id'])?.toString();
    if (orderId == null || orderId.isEmpty) return;
    final status = payload['status']?.toString();

    final index = orders.indexWhere((o) => (o.orderId ?? o.id) == orderId);
    if (index != -1 && status != null && status.isNotEmpty) {
      // Refresh verified data instead of mutating immutable model fields.
      loadOrders();
    }

    final detail = orderDetail.value;
    if (detail != null && (detail.orderId ?? detail.id) == orderId) {
      loadOrderDetail(detail.id!);
    }

    if (status != null && status.isNotEmpty) {
      Get.snackbar(
        'Order update',
        'Order status: ${getStatusLabel(status)}',
        snackPosition: SnackPosition.BOTTOM,
      );
    }
  }

  String getStatusLabel(String status) {
    if (status.isEmpty) return 'All';
    return status.replaceAll('_', ' ').split(' ').map((w) =>
      w.isNotEmpty ? '${w[0].toUpperCase()}${w.substring(1)}' : w
    ).join(' ');
  }

  Color getStatusColor(String status) {
    switch (status) {
      case 'pending': return Colors.orange;
      case 'confirmed': return Colors.blue;
      case 'processing': return Colors.indigo;
      case 'packed': return Colors.purple;
      case 'shipped': return Colors.teal;
      case 'out_for_delivery': return Colors.amber.shade800;
      case 'delivered': return Colors.green;
      case 'cancelled': return Colors.red;
      case 'return_requested': return Colors.deepOrange;
      case 'returned': return Colors.brown;
      case 'refunded': return Colors.grey;
      default: return Colors.grey;
    }
  }

  IconData getStatusIcon(String status) {
    switch (status) {
      case 'pending': return Icons.access_time;
      case 'confirmed': return Icons.check_circle_outline;
      case 'processing': return Icons.settings;
      case 'packed': return Icons.inventory_2;
      case 'shipped': return Icons.local_shipping;
      case 'out_for_delivery': return Icons.delivery_dining;
      case 'delivered': return Icons.check_circle;
      case 'cancelled': return Icons.cancel;
      case 'return_requested': return Icons.assignment_return;
      case 'returned': return Icons.keyboard_return;
      case 'refunded': return Icons.money_off;
      default: return Icons.help_outline;
    }
  }

  Future<void> loadOrders() async {
    isLoading.value = true;
    _page = 1;
    hasMore.value = true;
    try {
      final result = await _orderRepo.getOrders(
        page: _page,
        limit: AppConstants.paginationLimit,
        status: selectedStatus.value.isEmpty ? null : selectedStatus.value,
      );
      orders.value = result['orders'];
      final pagination = result['pagination'];
      if (pagination != null) {
        hasMore.value = _page < (pagination['totalPages'] ?? 1);
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to load orders',
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    if (isLoadingMore.value || !hasMore.value) return;
    isLoadingMore.value = true;
    _page++;
    try {
      final result = await _orderRepo.getOrders(
        page: _page,
        limit: AppConstants.paginationLimit,
        status: selectedStatus.value.isEmpty ? null : selectedStatus.value,
      );
      final newOrders = result['orders'] as List<OrderModel>;
      orders.addAll(newOrders);
      final pagination = result['pagination'];
      if (pagination != null) {
        hasMore.value = _page < (pagination['totalPages'] ?? 1);
      }
      if (newOrders.isEmpty) hasMore.value = false;
    } catch (e) {
      _page--;
    } finally {
      isLoadingMore.value = false;
    }
  }

  void filterByStatus(String status) {
    if (selectedStatus.value == status) return;
    selectedStatus.value = status;
    loadOrders();
  }

  Future<void> loadOrderDetail(String orderId) async {
    isLoadingDetail.value = true;
    orderInvoices.clear();
    try {
      orderDetail.value = await _orderRepo.getOrderById(orderId);
      await loadOrderInvoices(orderId);
    } catch (e) {
      Get.snackbar('Error', 'Failed to load order details',
          snackPosition: SnackPosition.BOTTOM);
    } finally {
      isLoadingDetail.value = false;
    }
  }

  Future<void> loadOrderInvoices(String orderId) async {
    isLoadingInvoices.value = true;
    try {
      orderInvoices.value = await _orderRepo.getOrderInvoices(orderId);
    } catch (_) {
      // Keep non-fatal if order has no invoices yet
    } finally {
      isLoadingInvoices.value = false;
    }
  }

  Future<void> handleInvoiceAction(
    Map<String, dynamic> invoice, {
    bool openAfterSave = true,
    bool shareSummary = false,
  }) async {
    final invoiceId = (invoice['_id'] ?? invoice['id'] ?? '').toString();
    if (invoiceId.isEmpty || activeInvoiceActionId.isNotEmpty) return;

    final invNumber = (invoice['invoiceNumber'] ?? invoiceId).toString();
    final safeName = 'invoice-${invNumber.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '')}.pdf';

    activeInvoiceActionId.value = invoiceId;
    try {
      var savedPath = _savedInvoicePaths[invoiceId];
      if (savedPath == null || savedPath.isEmpty) {
        final bytes = await _orderRepo.downloadInvoicePdfBytes(
          invoiceId,
          inline: openAfterSave,
        );
        savedPath = await saveClientInvoicePdf(bytes, safeName);
        _savedInvoicePaths[invoiceId] = savedPath;
      }

      if (shareSummary) {
        await Clipboard.setData(
          ClipboardData(
            text: 'Invoice $invNumber ($safeName)\nSaved: $savedPath',
          ),
        );
        if (savedPath.startsWith('/') || savedPath.contains(':\\')) {
          final uri = Uri.file(savedPath);
          if (await canLaunchUrl(uri)) {
            await launchUrl(uri, mode: LaunchMode.externalApplication);
          }
        }
        Get.snackbar(
          'Invoice Ready to Share',
          'Saved $safeName and copied details to clipboard',
          snackPosition: SnackPosition.BOTTOM,
        );
        return;
      }

      if (openAfterSave && (savedPath.startsWith('/') || savedPath.contains(':\\'))) {
        final uri = Uri.file(savedPath);
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      }

      Get.snackbar(
        'Invoice Downloaded',
        'Saved as $safeName',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: Colors.green.withValues(alpha: 0.12),
      );
    } catch (e) {
      Get.snackbar(
        'Invoice Error',
        e.toString().replaceFirst('Exception: ', ''),
        snackPosition: SnackPosition.BOTTOM,
      );
    } finally {
      activeInvoiceActionId.value = '';
    }
  }

  Future<void> cancelOrder(String orderId, {String? reason}) async {
    try {
      final updated = await _orderRepo.cancelOrder(orderId, reason: reason);
      // Update in list
      final index = orders.indexWhere((o) => o.id == orderId);
      if (index != -1) {
        orders[index] = updated;
      }
      // Update detail if viewing same order
      if (orderDetail.value?.id == orderId) {
        orderDetail.value = updated;
      }
      Get.snackbar('Success', 'Order cancelled successfully',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.green.withValues(alpha: 0.1));
    } catch (e) {
      Get.snackbar('Error', 'Failed to cancel order',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  void goToOrderDetail(String orderId) {
    Get.toNamed(AppRoutes.orderDetail, arguments: {'id': orderId});
  }

  void goToAddReview(String productId, String orderId) {
    Get.toNamed(AppRoutes.addReview, arguments: {
      'productId': productId,
      'orderId': orderId,
    });
  }
}
