import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/formatters.dart';
import '../../../data/models/order_model.dart';
import '../../../routes/app_routes.dart';
import '../../orders/orders_controller.dart';
import '../widgets/web_auth_gate.dart';
import '../widgets/web_shell.dart';
import '../widgets/web_theme.dart';

/// Website orders list. Uses the existing OrdersController.
class WebOrdersView extends GetView<OrdersController> {
  const WebOrdersView({super.key});

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd MMM yyyy, hh:mm a');
    return WebShell(
      child: WebAuthGate(
        child: WebContainer(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              WebSectionTitle(
                title: 'My Orders',
                subtitle: 'Track, view and manage your orders',
                actionLabel: 'Continue shopping',
                onAction: () => Get.toNamed(AppRoutes.products),
              ),
              Obx(() {
                final filters = controller.statusFilters;
                final selected = controller.selectedStatus.value;
                return Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: filters.map((status) {
                    final active = selected == status;
                    return ChoiceChip(
                      label: Text(controller.getStatusLabel(status)),
                      selected: active,
                      selectedColor: WebColors.amberSoft,
                      labelStyle: TextStyle(
                        fontSize: 12.5,
                        fontWeight:
                            active ? FontWeight.w800 : FontWeight.w600,
                        color: active ? WebColors.navy : WebColors.muted,
                      ),
                      onSelected: (_) => controller.filterByStatus(status),
                    );
                  }).toList(),
                );
              }),
              const SizedBox(height: 18),
              Obx(() {
                if (controller.isLoading.value && controller.orders.isEmpty) {
                  return Column(
                    children: List.generate(
                      4,
                      (i) => const Padding(
                        padding: EdgeInsets.only(bottom: 14),
                        child: WebSkeleton(height: 120, radius: 14),
                      ),
                    ),
                  );
                }
                if (controller.orders.isEmpty) {
                  return WebEmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: 'No orders yet',
                    subtitle:
                        'When you place an order it will appear here with live status updates.',
                    actionLabel: 'Start shopping',
                    onAction: () => Get.toNamed(AppRoutes.products),
                  );
                }
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final order in controller.orders)
                      _OrderCard(
                        order: order,
                        dateFormat: dateFormat,
                        statusLabel:
                            controller.getStatusLabel(order.status),
                        statusColor: controller.getStatusColor(order.status),
                      ),
                    const SizedBox(height: 8),
                    if (controller.hasMore.value)
                      Center(
                        child: OutlinedButton(
                          onPressed: controller.isLoadingMore.value
                              ? null
                              : controller.loadMore,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: WebColors.indigo,
                            side: const BorderSide(color: WebColors.indigo),
                          ),
                          child: Text(
                            controller.isLoadingMore.value
                                ? 'Loading...'
                                : 'Load more orders',
                          ),
                        ),
                      ),
                  ],
                );
              }),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({
    required this.order,
    required this.dateFormat,
    required this.statusLabel,
    required this.statusColor,
  });

  final OrderModel order;
  final DateFormat dateFormat;
  final String statusLabel;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
    final id = order.id ?? '';
    final orderNumber = order.orderId ?? id;
    final firstItems = order.items.take(3).toList();
    final extra = order.items.length - firstItems.length;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: WebPanel(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Order #$orderNumber',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: WebColors.text,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        order.createdAt != null
                            ? 'Placed on ${dateFormat.format(order.createdAt!.toLocal())}'
                            : 'Order date not available',
                        style: const TextStyle(
                          fontSize: 12,
                          color: WebColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                WebTag(
                  label: statusLabel,
                  color: statusColor,
                  background: statusColor.withValues(alpha: 0.12),
                ),
              ],
            ),
            const Divider(height: 22),
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final item in firstItems)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: 54,
                            height: 54,
                            child: (item.productImage ?? '').isNotEmpty
                                ? CachedNetworkImage(
                                    imageUrl: item.productImage!,
                                    fit: BoxFit.cover,
                                    memCacheWidth: 140,
                                    errorWidget: (_, __, ___) =>
                                        const ColoredBox(
                                      color: Color(0xFFF1F5F9),
                                    ),
                                  )
                                : const ColoredBox(
                                    color: Color(0xFFF1F5F9),
                                    child: Icon(
                                      Icons.image_outlined,
                                      color: WebColors.muted,
                                      size: 20,
                                    ),
                                  ),
                          ),
                        ),
                      if (extra > 0)
                        Text(
                          '+$extra more',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: WebColors.muted,
                          ),
                        ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${order.items.length} item${order.items.length == 1 ? '' : 's'}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: WebColors.muted,
                            ),
                          ),
                          Text(
                            formatMoney(order.totalAmount),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: WebColors.text,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                OutlinedButton(
                  onPressed: id.isEmpty
                      ? null
                      : () => Get.toNamed(
                            '/order-details/$id',
                            arguments: {'id': id},
                          ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: WebColors.indigo,
                    side: const BorderSide(color: WebColors.indigo),
                  ),
                  child: const Text('View details'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
