import 'package:get/get.dart';

import '../../core/constants/api_constants.dart';
import '../../services/api_client.dart';
import '../models/delivery_tracking_model.dart';

/// Reads the authorized tracking snapshot and server-computed route.
/// No coordinates, distance or ETA are generated on the device.
class DeliveryTrackingRepository {
  final ApiClient _api = Get.find<ApiClient>();

  Future<DeliveryTrackingSnapshot> getTracking(String orderId) async {
    final res = await _api.get(ApiConstants.orderTracking(orderId));
    final data = res.data is Map ? res.data['data'] : null;
    return DeliveryTrackingSnapshot.fromJson(
      Map<String, dynamic>.from(data as Map),
    );
  }

  Future<TrackingRoute> getRoute(String orderId, {String? subOrderId}) async {
    final res = await _api.get(
      ApiConstants.orderRoute(orderId),
      queryParameters: {
        if (subOrderId != null && subOrderId.isNotEmpty) 'subOrderId': subOrderId,
      },
    );
    final data = res.data is Map ? res.data['data'] : null;
    return TrackingRoute.fromJson(Map<String, dynamic>.from(data as Map));
  }
}
