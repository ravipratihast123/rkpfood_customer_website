import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../core/utils/safe_snackbar.dart';
import '../../data/models/notification_model.dart';
import '../../data/repositories/notification_repository.dart';
import '../../services/notification_service.dart';

class NotificationsController extends GetxController {
  final NotificationRepository _notificationRepo = NotificationRepository();

  final RxList<NotificationModel> notifications = <NotificationModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxBool isLoadingMore = false.obs;
  final RxBool hasMore = true.obs;
  final RxInt unreadCount = 0.obs;

  int _page = 1;

  @override
  void onInit() {
    super.onInit();
    loadNotifications();
  }

  Future<void> loadNotifications() async {
    isLoading.value = true;
    _page = 1;
    hasMore.value = true;
    try {
      final result = await _notificationRepo.getNotifications(page: _page, limit: 20);
      notifications.value = result['notifications'] as List<NotificationModel>;
      final pagination = result['pagination'];
      if (pagination != null) {
        hasMore.value = _page < (pagination['totalPages'] ?? 1);
      }
      unreadCount.value = await _notificationRepo.getUnreadCount();
      _syncGlobalUnread();
    } catch (e) {
      showSafeSnackbar('Error', 'Failed to load notifications');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> loadMore() async {
    if (isLoadingMore.value || !hasMore.value) return;
    isLoadingMore.value = true;
    _page++;
    try {
      final result = await _notificationRepo.getNotifications(page: _page, limit: 20);
      final newItems = result['notifications'] as List<NotificationModel>;
      notifications.addAll(newItems);
      final pagination = result['pagination'];
      if (pagination != null) {
        hasMore.value = _page < (pagination['totalPages'] ?? 1);
      }
      if (newItems.isEmpty) hasMore.value = false;
    } catch (e) {
      _page--;
    } finally {
      isLoadingMore.value = false;
    }
  }

  Future<void> markAsRead(String id) async {
    try {
      await _notificationRepo.markAsRead(id);
      final index = notifications.indexWhere((n) => n.id == id);
      if (index != -1) {
        notifications[index] = notifications[index].copyWith(isRead: true);
      }
      if (unreadCount.value > 0) unreadCount.value--;
      _syncGlobalUnread();
    } catch (_) {}
  }

  Future<void> markAllAsRead() async {
    try {
      await _notificationRepo.markAllAsRead();
      notifications.value = notifications.map((n) => n.copyWith(isRead: true)).toList();
      unreadCount.value = 0;
      _syncGlobalUnread();
      showSafeSnackbar(
        'Success',
        'All notifications marked as read',
        backgroundColor: Colors.green.withValues(alpha: 0.1),
      );
    } catch (e) {
      showSafeSnackbar('Error', 'Failed to mark all as read');
    }
  }

  Future<void> deleteNotification(String id) async {
    final index = notifications.indexWhere((n) => n.id == id);
    final removed = index != -1 ? notifications[index] : null;
    if (index != -1) {
      if (!notifications[index].isRead && unreadCount.value > 0) {
        unreadCount.value--;
      }
      _syncGlobalUnread();
      notifications.removeAt(index);
    }
    try {
      await _notificationRepo.deleteNotification(id);
    } catch (e) {
      if (removed != null && index != -1) {
        notifications.insert(index, removed);
        if (!removed.isRead) unreadCount.value++;
      }
      showSafeSnackbar('Error', 'Failed to delete notification');
    }
  }

  void _syncGlobalUnread() {
    if (Get.isRegistered<NotificationService>()) {
      Get.find<NotificationService>().unreadCount.value = unreadCount.value;
    }
  }
}
