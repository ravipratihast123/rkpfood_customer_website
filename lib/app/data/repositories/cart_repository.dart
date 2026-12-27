import 'package:get/get.dart';
import '../../services/api_client.dart';
import '../../core/constants/api_constants.dart';
import '../models/cart_model.dart';

class CartRepository {
  final ApiClient _api = Get.find<ApiClient>();

  Future<CartModel> getCart() async {
    final response = await _api.get(ApiConstants.cart);
    return CartModel.fromJson(response.data['data'] ?? {});
  }

  Future<CartModel> addToCart({required String productId, int quantity = 1, String? variantId}) async {
    final response = await _api.post(ApiConstants.addToCart, data: {
      'productId': productId, 'quantity': quantity, if (variantId != null) 'variantId': variantId,
    });
    return CartModel.fromJson(response.data['data'] ?? {});
  }

  Future<CartModel> updateCartItem({required String productId, required int quantity, String? variantId}) async {
    final response = await _api.put(ApiConstants.updateCart, data: {
      'productId': productId, 'quantity': quantity, if (variantId != null) 'variantId': variantId,
    });
    return CartModel.fromJson(response.data['data'] ?? {});
  }

  Future<CartModel> removeFromCart({required String productId, String? variantId}) async {
    final response = await _api.post(ApiConstants.removeFromCart, data: {
      'productId': productId, if (variantId != null) 'variantId': variantId,
    });
    return CartModel.fromJson(response.data['data'] ?? {});
  }

  Future<void> clearCart() async {
    await _api.delete(ApiConstants.clearCart);
  }

  Future<CartModel> saveForLater(String itemId) async {
    final response = await _api.post(ApiConstants.cartSaveForLater(itemId));
    return CartModel.fromJson(response.data['data'] ?? {});
  }

  Future<CartModel> moveToCart(String itemId) async {
    final response = await _api.post(ApiConstants.cartMoveToCart(itemId));
    return CartModel.fromJson(response.data['data'] ?? {});
  }

  Future<CartModel> removeSavedItem(String itemId) async {
    final response = await _api.delete(ApiConstants.cartRemoveSaved(itemId));
    return CartModel.fromJson(response.data['data'] ?? {});
  }

  Future<Map<String, dynamic>> applyCoupon(String code) async {
    final response = await _api.post(ApiConstants.applyCoupon, data: {'code': code});
    return response.data['data'] ?? {};
  }
}
