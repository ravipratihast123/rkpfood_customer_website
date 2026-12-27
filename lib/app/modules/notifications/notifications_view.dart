import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_lottie_widgets.dart';
import '../../widgets/shimmer_loading.dart';
import 'notifications_controller.dart';

class NotificationsView extends GetView<NotificationsController> {
  const NotificationsView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        centerTitle: true,
        actions: [
          Obx(() => controller.unreadCount.value > 0
              ? TextButton(
                  onPressed: controller.markAllAsRead,
                  child: const Text('Mark all as read'),
                )
              : const SizedBox.shrink()),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const ShimmerListLoading(count: 6);
        }

        if (controller.notifications.isEmpty) {
          return const EmptyStateWidget(
            icon: Icons.notifications_none_outlined,
            title: 'No notifications',
            subtitle: 'You are all caught up!',
          );
        }

        return RefreshIndicator(
          onRefresh: controller.loadNotifications,
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification is ScrollEndNotification &&
                  notification.metrics.extentAfter < 200) {
                controller.loadMore();
              }
              return false;
            },
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: controller.notifications.length +
                  (controller.hasMore.value ? 1 : 0),
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                if (index == controller.notifications.length) {
                  return const Center(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: AppInlineLoader(size: 28, label: 'Loading more...'),
                    ),
                  );
                }
                final item = controller.notifications[index];
                return _buildNotificationCard(context, item);
              },
            ),
          ),
        );
      }),
    );
  }

  Widget _buildNotificationCard(BuildContext context, item) {
    final dateStr = item.createdAt != null
        ? DateFormat('dd MMM, hh:mm a').format(item.createdAt!)
        : '';

    return Dismissible(
      key: Key(item.id ?? UniqueKey().toString()),
      direction: DismissDirection.endToStart,
      onDismissed: (_) {
        if (item.id != null) {
          controller.deleteNotification(item.id!);
        }
      },
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: Colors.red.shade400,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      child: Card(
        elevation: item.isRead ? 0 : 2,
        color: item.isRead ? Theme.of(context).cardColor : AppColors.primary.withValues(alpha: 0.05),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: item.isRead
              ? BorderSide.none
              : const BorderSide(color: AppColors.primaryLight, width: 1),
        ),
        child: InkWell(
          onTap: () {
            if (!item.isRead && item.id != null) {
              controller.markAsRead(item.id!);
            }
          },
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildIcon(item.type),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              item.title ?? 'Notification',
                              style: TextStyle(
                                fontWeight: item.isRead ? FontWeight.w500 : FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          if (!item.isRead)
                            Container(
                              width: 8,
                              height: 8,
                              decoration: const BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        item.body ?? '',
                        style: const TextStyle(
                          color: AppColors.textSecondary,
                          fontSize: 13,
                        ),
                      ),
                      if (dateStr.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          dateStr,
                          style: const TextStyle(
                            color: AppColors.textHint,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIcon(String? type) {
    IconData icon;
    Color color;

    switch (type) {
      case 'order':
        icon = Icons.shopping_bag_outlined;
        color = AppColors.primary;
        break;
      case 'payment':
        icon = Icons.payment_outlined;
        color = AppColors.success;
        break;
      case 'coupon':
        icon = Icons.local_offer_outlined;
        color = AppColors.secondary;
        break;
      case 'system':
      default:
        icon = Icons.notifications_outlined;
        color = AppColors.accent;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 20),
    );
  }
}
