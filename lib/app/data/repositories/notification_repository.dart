import 'package:get/get.dart';
import '../../services/api_client.dart';
import '../../core/constants/api_constants.dart';
import '../models/notification_model.dart';

class NotificationRepository {
  final ApiClient _api = Get.find<ApiClient>();

  Future<Map<String, dynamic>> getNotifications({int page = 1, int limit = 20}) async {
    final response = await _api.get(ApiConstants.notifications, queryParameters: {'page': page, 'limit': limit});
    final notifications = (response.data['data'] as List?)?.map((e) => NotificationModel.fromJson(e)).toList() ?? [];
    return {'notifications': notifications, 'pagination': response.data['pagination']};
  }

  Future<void> markAsRead(String id) async {
    await _api.put('${ApiConstants.notifications}/$id/read');
  }

  Future<void> markAllAsRead() async {
    await _api.put('${ApiConstants.notifications}/read-all');
  }

  Future<int> getUnreadCount() async {
    final response = await _api.get('${ApiConstants.notifications}/unread-count');
    return response.data['data']?['count'] ?? 0;
  }

  Future<void> deleteNotification(String id) async {
    await _api.delete('${ApiConstants.notifications}/$id');
  }
}
