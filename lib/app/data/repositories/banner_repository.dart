import 'package:get/get.dart';

import '../../core/constants/api_constants.dart';
import '../../services/api_client.dart';
import '../models/banner_model.dart';

class BannerRepository {
  final ApiClient _api = Get.find<ApiClient>();

  /// Published, active home carousel banners managed from the admin panel.
  Future<List<BannerModel>> getHomeBanners() async {
    final response = await _api.get(
      ApiConstants.banners,
      queryParameters: {'placement': 'home_carousel', 'limit': 10},
    );
    final list = response.data['data'] as List? ?? [];
    return list
        .whereType<Map>()
        .map((e) => BannerModel.fromJson(Map<String, dynamic>.from(e)))
        .where((b) => b.hasValidImage && b.status == 'published')
        .toList();
  }
}
