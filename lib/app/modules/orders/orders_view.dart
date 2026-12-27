import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_constants.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_lottie_widgets.dart';
import '../../widgets/shimmer_loading.dart';
import 'orders_controller.dart';

class OrdersView extends GetView<OrdersController> {
  const OrdersView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Orders'), centerTitle: true),
      body: Column(
        children: [
          // Status filter chips
          _buildStatusFilter(),
          // Orders list
          Expanded(child: _buildOrdersList()),
        ],
      ),
    );
  }

  Widget _buildStatusFilter() {
    return SizedBox(
      height: 50,
      child: Obx(() => ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        itemCount: controller.statusFilters.length,
        itemBuilder: (context, index) {
          final status = controller.statusFilters[index];
          final isSelected = controller.selectedStatus.value == status;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(controller.getStatusLabel(status)),
              selected: isSelected,
              onSelected: (_) => controller.filterByStatus(status),
              selectedColor: AppColors.primary.withValues(alpha: 0.15),
              checkmarkColor: AppColors.primary,
              labelStyle: TextStyle(
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                fontSize: 12,
              ),
            ),
          );
        },
      )),
    );
  }

  Widget _buildOrdersList() {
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
            padding: const EdgeInsets.all(16),
            itemCount: controller.orders.length + (controller.hasMore.value ? 1 : 0),
            itemBuilder: (context, index) {
              if (index == controller.orders.length) {
                return const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: AppInlineLoader(size: 28, label: 'Loading orders...'),
                  ),
                );
              }
              return _buildOrderCard(controller.orders[index]);
            },
          ),
        ),
      );
    });
  }

  Widget _buildOrderCard(order) {
    final dateStr = order.createdAt != null
        ? DateFormat('dd MMM yyyy, hh:mm a').format(order.createdAt!)
        : 'N/A';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => controller.goToOrderDetail(order.id!),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Order header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Order #${order.orderId ?? order.id?.substring(0, 8) ?? ''}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  _buildStatusBadge(order.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(dateStr, style: const TextStyle(
                color: AppColors.textSecondary, fontSize: 12,
              )),
              const Divider(height: 20),
              // Items preview
              ...order.items.take(3).map<Widget>((item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: item.productImage != null
                          ? Image.network(item.productImage!, width: 48, height: 48, fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => Container(
                                width: 48, height: 48,
                                color: AppColors.inputFill,
                                child: const Icon(Icons.image_not_supported, size: 20),
                              ))
                          : Container(
                              width: 48, height: 48,
                              color: AppColors.inputFill,
                              child: const Icon(Icons.shopping_bag, size: 20),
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
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                          ),
                          Text(
                            'Qty: ${item.quantity} × ${AppConstants.currency}${item.priceInRupees.toStringAsFixed(0)}',
                            style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )),
              if (order.items.length > 3)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    '+${order.items.length - 3} more item(s)',
                    style: const TextStyle(color: AppColors.primary, fontSize: 12),
                  ),
                ),
              const Divider(height: 20),
              // Total
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Total', style: TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    '${AppConstants.currency}${order.totalInRupees.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: controller.getStatusColor(status).withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(controller.getStatusIcon(status),
              size: 14, color: controller.getStatusColor(status)),
          const SizedBox(width: 4),
          Text(
            controller.getStatusLabel(status),
            style: TextStyle(
              color: controller.getStatusColor(status),
              fontWeight: FontWeight.w600,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}
