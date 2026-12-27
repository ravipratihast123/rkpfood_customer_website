import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../data/models/order_model.dart';
import '../../services/realtime_service.dart';
import '../../core/constants/app_assets.dart';
import '../../core/constants/app_constants.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_lottie_widgets.dart';
import '../../widgets/shimmer_loading.dart';
import 'orders_controller.dart';

class OrderDetailView extends GetView<OrdersController> {
  const OrderDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    final args = Get.arguments as Map<String, dynamic>?;
    final orderId = args?['id'] as String?;

    if (orderId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.loadOrderDetail(orderId);
      });
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Order Details'), centerTitle: true),
      body: Obx(() {
        if (controller.isLoadingDetail.value) {
          return const ShimmerListLoading(count: 8);
        }

        final order = controller.orderDetail.value;
        if (order == null) {
          return const EmptyStateWidget(
            icon: Icons.error_outline,
            title: 'Order not found',
          );
        }

        return RefreshIndicator(
          onRefresh: () => controller.loadOrderDetail(orderId!),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 880),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildOrderHeader(order),
                    const SizedBox(height: 16),
                    _buildStatusStepper(order),
                    const SizedBox(height: 16),
                    if (_hasLiveTracking(order)) ...[
                      _buildTrackDeliveryCard(order),
                      const SizedBox(height: 16),
                    ],
                    if (_activeOtpSub(order) != null) ...[
                      _buildOtpCard(_activeOtpSub(order)!),
                      const SizedBox(height: 16),
                    ],
                    if (_codSub(order) != null) ...[
                      _buildCodPaymentCard(order, _codSub(order)!),
                      const SizedBox(height: 16),
                    ],
                    _buildInvoiceSection(context, order),
                    const SizedBox(height: 16),
                    _buildItemsList(order),
                    const SizedBox(height: 16),
                    _buildShippingAddress(order),
                    const SizedBox(height: 16),
                    _buildPaymentInfo(order),
                    const SizedBox(height: 16),
                    _buildPriceSummary(order),
                    const SizedBox(height: 16),
                    if (order.status == 'pending' || order.status == 'confirmed')
                      _buildCancelButton(order),
                    const SizedBox(height: 32),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  static const _liveTrackingStatuses = [
    'assigned',
    'accepted',
    'picked_up',
    'out_for_delivery',
    'arrived',
  ];

  bool _hasLiveTracking(OrderModel order) {
    if (['cancelled', 'returned', 'refunded'].contains(order.status)) {
      return false;
    }
    return order.subOrders.any(
      (sub) => _liveTrackingStatuses.contains(sub.deliveryStatus),
    );
  }

  Widget _buildTrackDeliveryCard(OrderModel order) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          Get.toNamed(
            AppRoutes.orderTracking,
            arguments: {'orderId': order.id},
          );
        },
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.near_me_rounded,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Track delivery live',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14.5,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'See your delivery partner on the map with live route and ETA.',
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _trackingAsset(String status) {
    if (status == 'delivered') return AppAssets.packageDelivered;
    if (status == 'shipped' || status == 'out_for_delivery') {
      return AppAssets.deliveryTruck;
    }
    if (status == 'cancelled') return AppAssets.genericError;
    if (status == 'processing' || status == 'packed') return AppAssets.paymentProcessing;
    return AppAssets.orderTracking;
  }

  Widget _buildOrderHeader(order) {
    final dateStr = order.createdAt != null
        ? DateFormat('dd MMM yyyy, hh:mm a').format(order.createdAt!)
        : 'N/A';

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    'Order #${order.orderId ?? order.id?.substring(0, 8) ?? ''}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: controller.getStatusColor(order.status).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        controller.getStatusLabel(order.status),
                        style: TextStyle(
                          color: controller.getStatusColor(order.status),
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Obx(() {
                      final connected = Get.isRegistered<RealtimeService>()
                          ? Get.find<RealtimeService>().isConnected.value
                          : false;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: (connected ? Colors.green : Colors.grey).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.wifi,
                              size: 12,
                              color: connected ? Colors.green : Colors.grey,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              connected ? 'Live' : 'Auto',
                              style: TextStyle(
                                color: connected ? Colors.green : Colors.grey,
                                fontWeight: FontWeight.w600,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Placed on $dateStr',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            const SizedBox(height: 4),
            Text(
              'Payment: ${order.paymentMethod.toUpperCase()} • ${order.paymentStatus.toUpperCase()}',
              style: TextStyle(
                color: order.paymentStatus == 'paid' ? AppColors.success : AppColors.warning,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                AppLottieAnimation(
                  assetPath: _trackingAsset(order.status),
                  width: 64,
                  height: 64,
                  semanticLabel: 'Order status animation',
                  fallbackIcon: Icons.local_shipping_outlined,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    controller.getStatusLabel(order.status),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusStepper(order) {
    final allStatuses = [
      'pending', 'confirmed', 'processing', 'packed', 'shipped', 'out_for_delivery', 'delivered'
    ];

    if (order.status == 'cancelled') {
      return Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: Colors.red.shade50,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(Icons.cancel, color: Colors.red.shade700, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Order Cancelled', style: TextStyle(
                      fontWeight: FontWeight.bold, color: Colors.red.shade700, fontSize: 16)),
                    const SizedBox(height: 4),
                    const Text('This order has been cancelled.',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    final currentIndex = allStatuses.indexOf(order.status);

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Order Status', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 16),
            ...List.generate(allStatuses.length, (index) {
              final isCompleted = index <= currentIndex;
              final isCurrent = index == currentIndex;
              final isLast = index == allStatuses.length - 1;
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    children: [
                      Container(
                        width: 24, height: 24,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isCompleted ? AppColors.primary : AppColors.divider,
                          border: isCurrent ? Border.all(color: AppColors.primary, width: 3) : null,
                        ),
                        child: isCompleted
                            ? const Icon(Icons.check, size: 14, color: Colors.white)
                            : null,
                      ),
                      if (!isLast)
                        Container(
                          width: 2, height: 32,
                          color: isCompleted ? AppColors.primary : AppColors.divider,
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      controller.getStatusLabel(allStatuses[index]),
                      style: TextStyle(
                        fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                        color: isCompleted ? AppColors.textPrimary : AppColors.textHint,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }

  SubOrderDeliveryModel? _activeOtpSub(OrderModel order) {
    for (final sub in order.subOrders) {
      if (sub.deliveryStatus == 'arrived' &&
          sub.deliveryOtp != null &&
          sub.deliveryOtp!.isNotEmpty) {
        final expires = sub.deliveryOtpExpires;
        if (expires == null || expires.isAfter(DateTime.now())) return sub;
      }
    }
    return null;
  }

  SubOrderDeliveryModel? _codSub(OrderModel order) {
    if (order.paymentMethod.toLowerCase() != 'cod') return null;
    for (final sub in order.subOrders) {
      if (sub.deliveryStatus == 'delivered' ||
          sub.codPaymentStatus != 'not_applicable' ||
          sub.codQrId != null) {
        return sub;
      }
    }
    return null;
  }

  Widget _buildOtpCard(SubOrderDeliveryModel sub) {
    final expires = sub.deliveryOtpExpires;
    final expiryText = expires != null
        ? DateFormat('hh:mm a').format(expires.toLocal())
        : '';
    return Card(
      color: AppColors.primary.withValues(alpha: 0.06),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: AppColors.primary.withValues(alpha: 0.35)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.lock_open_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Delivery OTP',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
                if (sub.deliveryManName != null && sub.deliveryManName!.isNotEmpty)
                  Text(
                    'Partner: ${sub.deliveryManName}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            const Text(
              'Your delivery partner has arrived. Show this OTP to the delivery partner to complete the delivery.',
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 14),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.primary.withValues(alpha: 0.35)),
                ),
                child: Text(
                  sub.deliveryOtp!.split('').join(' '),
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 4,
                    color: AppColors.primary,
                  ),
                ),
              ),
            ),
            if (expiryText.isNotEmpty) ...[
              const SizedBox(height: 8),
              Center(
                child: Text(
                  'Valid until $expiryText. Do not share with anyone else.',
                  style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCodPaymentCard(OrderModel order, SubOrderDeliveryModel sub) {
    final paid = sub.isCodPaid || order.paymentStatus.toLowerCase() == 'paid';
    final amount = sub.totalAmount > 0 ? sub.totalInRupees : order.totalInRupees;
    final qrImage = _qrImage(sub.codQrImageUrl);
    final status = sub.codPaymentStatus.toLowerCase();

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  paid ? Icons.verified_rounded : Icons.qr_code_2_rounded,
                  color: paid ? AppColors.success : AppColors.primary,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'COD Payment',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            if (paid) ...[
              Text(
                'Payment received: ${AppConstants.currency}${amount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 15,
                  color: AppColors.success,
                ),
              ),
              const SizedBox(height: 4),
              if (sub.codPaymentId != null)
                Text(
                  'Payment ID: ${sub.codPaymentId}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
              if (sub.codPaidAt != null)
                Text(
                  'Paid at: ${DateFormat('dd MMM yyyy, hh:mm a').format(sub.codPaidAt!.toLocal())}',
                  style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                ),
            ] else if (sub.deliveryStatus != 'delivered') ...[
              const Text(
                'COD QR is created automatically after your delivery partner verifies the OTP.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ] else if (status == 'expired') ...[
              const Text(
                'The payment QR expired. Please contact support or wait for the delivery partner to refresh payment.',
                style: TextStyle(fontSize: 13, color: Colors.red),
              ),
            ] else if (qrImage != null) ...[
              Text(
                'Pay ${AppConstants.currency}${amount.toStringAsFixed(2)}. Scan this QR with any UPI app or tap the Pay button.',
                style: const TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
              const SizedBox(height: 12),
              Center(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.divider),
                  ),
                  child: qrImage,
                ),
              ),
              const SizedBox(height: 10),
              if (sub.codQrExpiresAt != null)
                Center(
                  child: Text(
                    'QR valid until ${DateFormat('hh:mm a').format(sub.codQrExpiresAt!.toLocal())}',
                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                  ),
                ),
              if (sub.codPaymentLinkUrl != null && sub.codPaymentLinkUrl!.isNotEmpty) ...[
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _openPaymentLink(sub.codPaymentLinkUrl!),
                    icon: const Icon(Icons.payments_rounded),
                    label: Text(
                      'Pay ${AppConstants.currency}${amount.toStringAsFixed(2)}',
                    ),
                  ),
                ),
              ],
            ] else ...[
              const Text(
                'Delivery completed. Payment QR is being generated. Pull to refresh in a moment.',
                style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget? _qrImage(String? value) {
    if (value == null || value.isEmpty) return null;
    Widget broken(_, __, ___) => const Icon(Icons.broken_image_outlined, size: 64);
    if (value.startsWith('data:image')) {
      final comma = value.indexOf(',');
      if (comma <= 0) return null;
      try {
        final bytes = Uint8List.fromList(base64Decode(value.substring(comma + 1)));
        return Image.memory(
          bytes,
          width: 220,
          height: 220,
          fit: BoxFit.contain,
          errorBuilder: broken,
        );
      } catch (_) {
        return null;
      }
    }
    return Image.network(
      value,
      width: 220,
      height: 220,
      fit: BoxFit.contain,
      errorBuilder: broken,
    );
  }

  Future<void> _openPaymentLink(String url) async {
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) {
      Get.snackbar('Payment', 'Could not open the payment page',
          snackPosition: SnackPosition.BOTTOM);
    }
  }

  Widget _buildItemsList(order) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Items (${order.items.length})',
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 12),
            ...order.items.map<Widget>((item) => Container(
              margin: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: item.productImage != null
                        ? Image.network(item.productImage!, width: 64, height: 64, fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 64, height: 64, color: AppColors.inputFill,
                              child: const Icon(Icons.image_not_supported),
                            ))
                        : Container(
                            width: 64, height: 64, color: AppColors.inputFill,
                            child: const Icon(Icons.shopping_bag),
                          ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.productName ?? 'Product',
                            style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 14)),
                        const SizedBox(height: 4),
                        if (item.sellerName != null)
                          Text('Sold by: ${item.sellerName}',
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text(
                          'Qty: ${item.quantity} × ${AppConstants.currency}${item.priceInRupees.toStringAsFixed(0)}',
                          style: const TextStyle(fontSize: 13),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${AppConstants.currency}${item.subtotalInRupees.toStringAsFixed(0)}',
                          style: const TextStyle(fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                      ],
                    ),
                  ),
                  if (order.status == 'delivered' && item.productId != null)
                    IconButton(
                      onPressed: () => controller.goToAddReview(item.productId!, order.id!),
                      icon: const Icon(Icons.rate_review_outlined, color: AppColors.primary),
                      tooltip: 'Write Review',
                    ),
                ],
              ),
            )),
          ],
        ),
      ),
    );
  }

  Widget _buildShippingAddress(order) {
    final addr = order.shippingAddress;
    if (addr == null) return const SizedBox.shrink();

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Shipping Address',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.person_outline, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 8),
                Text(addr.fullName ?? '', style: const TextStyle(fontWeight: FontWeight.w500)),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.phone_outlined, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 8),
                Text(addr.phone ?? '', style: const TextStyle(fontSize: 13)),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.location_on_outlined, size: 16, color: AppColors.textSecondary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(addr.fullAddress,
                      style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentInfo(order) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Payment Information',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 12),
            _infoRow('Method', order.paymentMethod.toUpperCase()),
            _infoRow('Status', order.paymentStatus.toUpperCase()),
            if (order.razorpayPaymentId != null)
              _infoRow('Payment ID', order.razorpayPaymentId!),
          ],
        ),
      ),
    );
  }

  Widget _buildInvoiceSection(BuildContext context, order) {
    final isPackedOrLater = const [
      'packed',
      'shipped',
      'out_for_delivery',
      'delivered',
    ].contains(order.status);

    return Obx(() {
      final invoices = controller.orderInvoices;
      final loading = controller.isLoadingInvoices.value;
      if (!isPackedOrLater && invoices.isEmpty && !loading) {
        return const SizedBox.shrink();
      }

      return Card(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.receipt_long_rounded,
                        color: AppColors.primary, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Order Invoice & Tax Summary',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                  if (order.id != null)
                    IconButton(
                      onPressed: () => controller.loadOrderInvoices(order.id!),
                      icon: const Icon(Icons.refresh_rounded, size: 20),
                      tooltip: 'Refresh invoice status',
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(minHeight: 3),
                )
              else if (invoices.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Your order is packed. Your PDF invoice is being finalized and will appear here momentarily.',
                    style: TextStyle(fontSize: 13),
                  ),
                )
              else
                ...invoices.map((inv) {
                  final invId = (inv['_id'] ?? inv['id'] ?? '').toString();
                  final invNum = (inv['invoiceNumber'] ?? 'Invoice').toString();
                  final isTax = inv['invoiceType'] == 'tax_invoice';
                  final grandTotalPaise = (inv['grandTotal'] ?? inv['total'] ?? 0) as num;
                  final emailStatus = (inv['emailStatus'] ?? 'pending').toString();
                  final generatedAt = inv['generatedAt'] ?? inv['createdAt'];
                  final dateLabel = generatedAt != null
                      ? DateFormat('dd MMM yyyy').format(
                          DateTime.tryParse(generatedAt.toString()) ?? DateTime.now(),
                        )
                      : '-';
                  final busy = controller.activeInvoiceActionId.value == invId;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Theme.of(context).dividerColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                invNum,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: AppColors.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                isTax ? 'TAX INVOICE' : 'COMMERCIAL INVOICE',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: 12,
                          runSpacing: 4,
                          children: [
                            Text(
                              'Date: $dateLabel',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            Text(
                              'Amount: ${AppConstants.currency}${(grandTotalPaise / 100).toStringAsFixed(2)}',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  emailStatus == 'sent'
                                      ? Icons.mark_email_read_outlined
                                      : Icons.schedule_send_outlined,
                                  size: 13,
                                  color: emailStatus == 'sent'
                                      ? AppColors.success
                                      : AppColors.textSecondary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  emailStatus == 'sent'
                                      ? 'Email Sent'
                                      : 'Email: ${emailStatus.toUpperCase()}',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: emailStatus == 'sent'
                                        ? AppColors.success
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ElevatedButton.icon(
                              onPressed: busy
                                  ? null
                                  : () => controller.handleInvoiceAction(
                                        inv,
                                        openAfterSave: true,
                                      ),
                              icon: busy
                                  ? const SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(Icons.picture_as_pdf_rounded, size: 16),
                              label: Text(busy ? 'Loading...' : 'View / Download PDF'),
                              style: ElevatedButton.styleFrom(
                                minimumSize: const Size(0, 38),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                              ),
                            ),
                            OutlinedButton.icon(
                              onPressed: busy
                                  ? null
                                  : () => controller.handleInvoiceAction(
                                        inv,
                                        openAfterSave: false,
                                        shareSummary: true,
                                      ),
                              icon: const Icon(Icons.share_outlined, size: 16),
                              label: const Text('Share'),
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(0, 38),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 8),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
      );
    });
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildPriceSummary(order) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Price Summary',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
            const SizedBox(height: 12),
            _priceRow('Subtotal', order.subtotalInRupees),
            _priceRow('Shipping', order.shippingInRupees),
            _priceRow('Tax', order.taxInRupees),
            if (order.discountAmount > 0)
              _priceRow('Discount', -order.discountInRupees, isDiscount: true),
            if (order.couponCode != null && order.couponCode!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.local_offer, size: 14, color: AppColors.success),
                  const SizedBox(width: 6),
                  Text('Coupon: ${order.couponCode}',
                      style: const TextStyle(color: AppColors.success, fontSize: 12)),
                ],
              ),
            ],
            const Divider(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                Text(
                  '${AppConstants.currency}${order.totalInRupees.toStringAsFixed(0)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 18, color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _priceRow(String label, double amount, {bool isDiscount = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
          Text(
            '${isDiscount ? '- ' : ''}${AppConstants.currency}${amount.abs().toStringAsFixed(0)}',
            style: TextStyle(
              fontWeight: FontWeight.w500, fontSize: 13,
              color: isDiscount ? AppColors.success : AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCancelButton(order) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () => _showCancelDialog(order.id!),
        icon: const Icon(Icons.cancel_outlined, color: Colors.red),
        label: const Text('Cancel Order', style: TextStyle(color: Colors.red)),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: Colors.red),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }

  void _showCancelDialog(String orderId) {
    final reasonController = TextEditingController();
    Get.dialog(
      AlertDialog(
        title: const Text('Cancel Order'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Are you sure you want to cancel this order?'),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                hintText: 'Reason for cancellation (optional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 3,
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('No, Keep It')),
          ElevatedButton(
            onPressed: () {
              Get.back();
              controller.cancelOrder(orderId,
                  reason: reasonController.text.trim().isEmpty
                      ? null : reasonController.text.trim());
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );
  }
}
