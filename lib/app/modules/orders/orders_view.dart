import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../core/constants/app_constants.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_design.dart';
import '../../widgets/app_lottie_widgets.dart';
import '../../widgets/shimmer_loading.dart';
import 'orders_controller.dart';

/// Order history with premium filter pills and elevated order cards.
class OrdersView extends GetView<OrdersController> {
  const OrdersView({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(title: const Text('My Orders')),
      body: Column(
        children: [
          _buildStatusFilter(context),
          Expanded(child: _buildOrdersList(context)),
        ],
      ),
    );
  }

  Widget _buildStatusFilter(BuildContext context) {
    final palette = context.palette;
    return SizedBox(
      height: 54,
      child: Obx(
        () => ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          itemCount: controller.statusFilters.length,
          itemBuilder: (context, index) {
            final status = controller.statusFilters[index];
            final isSelected = controller.selectedStatus.value == status;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  onTap: () => controller.filterByStatus(status),
                  child: AnimatedContainer(
                    duration: AppDurations.normal,
                    curve: AppDurations.curve,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 9,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : palette.surface,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : palette.border,
                      ),
                      boxShadow: isSelected
                          ? AppShadows.card(Theme.of(context).brightness)
                          : null,
                    ),
                    child: Text(
                      controller.getStatusLabel(status),
                      style: TextStyle(
                        color: isSelected ? Colors.white : palette.textSecondary,
                        fontWeight:
                            isSelected ? FontWeight.w700 : FontWeight.w500,
                        fontSize: 12.5,
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildOrdersList(BuildContext context) {
    return Obx(() {
      if (controller.isLoading.value) {
        return const ShimmerListLoading(count: 5);
      }

      if (controller.orders.isEmpty) {
        return EmptyStateWidget(
          icon: Icons.shopping_bag_outlined,
          title: 'No orders yet',
          subtitle: 'Your orders will appear here once you place one.',
          buttonText: 'Start Shopping',
          onPressed: () => Get.offAllNamed('/main'),
        );
      }

      return RefreshIndicator(
        onRefresh: controller.loadOrders,
        child: NotificationListener<ScrollNotification>(
          onNotification: (notification) {
            if (notification is ScrollEndNotification &&
                notification.metrics.extentAfter < 200) {
              controller.loadMore();
            }
            return false;
          },
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
            itemCount:
                controller.orders.length + (controller.hasMore.value ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == controller.orders.length) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: AppInlineLoader(size: 28, label: 'Loading orders...'),
                  ),
                );
              }
              return _buildOrderCard(context, controller.orders[index]);
            },
          ),
        ),
      );
    });
  }

  Widget _buildOrderCard(BuildContext context, dynamic order) {
    final palette = context.palette;
    final brightness = Theme.of(context).brightness;
    final dateStr = order.createdAt != null
        ? DateFormat('dd MMM yyyy, hh:mm a').format(order.createdAt!)
        : 'N/A';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: palette.border),
        boxShadow: AppColors.softShadow(brightness),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => controller.goToOrderDetail(order.id!),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Order #${order.orderId ?? order.id?.substring(0, 8) ?? ''}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: palette.textPrimary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    _buildStatusBadge(order.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  dateStr,
                  style: TextStyle(
                    color: palette.textSecondary,
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                Divider(height: 1, color: palette.border),
                const SizedBox(height: 14),
                ...order.items.take(3).map<Widget>(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: item.productImage != null
                              ? Image.network(
                                  item.productImage!,
                                  width: 52,
                                  height: 52,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, __, ___) => Container(
                                    width: 52,
                                    height: 52,
                                    color: palette.surfaceAlt,
                                    child: Icon(
                                      Icons.image_not_supported_outlined,
                                      size: 20,
                                      color: palette.textHint,
                                    ),
                                  ),
                                )
                              : Container(
                                  width: 52,
                                  height: 52,
                                  color: palette.surfaceAlt,
                                  child: Icon(
                                    Icons.shopping_bag_outlined,
                                    size: 20,
                                    color: palette.textHint,
                                  ),
                                ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.productName ?? 'Product',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: palette.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Qty: ${item.quantity} × ${AppConstants.currency}${item.priceInRupees.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (order.items.length > 3)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      '+${order.items.length - 3} more item(s)',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Divider(height: 1, color: palette.border),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                        color: palette.textSecondary,
                      ),
                    ),
                    Text(
                      '${AppConstants.currency}${order.totalInRupees.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    final color = controller.getStatusColor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(controller.getStatusIcon(status), size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            controller.getStatusLabel(status),
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
