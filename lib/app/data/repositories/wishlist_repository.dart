import 'package:get/get.dart';
import '../../services/api_client.dart';
import '../../core/constants/api_constants.dart';
import '../models/product_model.dart';

class WishlistRepository {
  final ApiClient _api = Get.find<ApiClient>();

  Future<List<ProductModel>> getWishlist() async {
    final response = await _api.get(ApiConstants.wishlist);
    return (response.data['data'] as List?)?.map((e) => ProductModel.fromJson(e is Map && e.containsKey('product') ? e['product'] : e)).toList() ?? [];
  }

  Future<void> addToWishlist(String productId) async {
    await _api.post(ApiConstants.addToWishlist, data: {'productId': productId});
  }

  Future<void> removeFromWishlist(String productId) async {
    await _api.delete('${ApiConstants.removeFromWishlist}/$productId');
  }

  Future<bool> isInWishlist(String productId) async {
    try {
      final response = await _api.get('${ApiConstants.wishlist}/check/$productId');
      return response.data['data']?['isInWishlist'] ?? false;
    } catch (_) {
      return false;
    }
  }
}
