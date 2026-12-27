import 'dart:async';

import 'package:dio/dio.dart' show DioException;
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../core/utils/safe_snackbar.dart';
import '../../data/models/product_model.dart';
import '../../data/repositories/cart_repository.dart';
import '../../data/repositories/wishlist_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/realtime_service.dart';
import '../../services/session_manager.dart'
    show SessionManager, SessionStatus;

/// App-wide wishlist state.
///
/// Registered permanently so every product card can render and toggle the same
/// wishlist without its own API call.
class WishlistController extends GetxController {
  final WishlistRepository _wishlistRepo = WishlistRepository();
  final CartRepository _cartRepo = CartRepository();

  final RxList<ProductModel> wishlistItems = <ProductModel>[].obs;
  final RxBool isLoading = true.obs;
  final RxString errorMessage = ''.obs;
  final RxSet<String> _pending = <String>{}.obs;

  Worker? _catalogWorker;
  Worker? _sessionWorker;
  Timer? _catalogDebounce;

  bool get _hasActiveSession =>
      Get.isRegistered<SessionManager>() &&
      Get.find<SessionManager>().hasActiveSession;

  bool isWishlisted(String? productId) =>
      productId != null && wishlistItems.any((p) => p.id == productId);

  bool isPending(String? productId) =>
      productId != null && _pending.contains(productId);

  @override
  void onInit() {
    super.onInit();
    _listenToCatalog();
    _listenToSession();
    // Load only when a session exists; the session listener loads the wishlist
    // after sign-in and clears it after sign-out.
    if (_hasActiveSession) {
      loadWishlist();
    } else {
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    _catalogDebounce?.cancel();
    _catalogWorker?.dispose();
    _sessionWorker?.dispose();
    super.onClose();
  }

  void _listenToSession() {
    if (!Get.isRegistered<SessionManager>()) return;
    _sessionWorker = ever<SessionStatus>(
      Get.find<SessionManager>().status,
      (status) {
        if (status == SessionStatus.authenticated ||
            status == SessionStatus.offlineCached) {
          loadWishlist(silent: true);
        } else if (status == SessionStatus.unauthenticated) {
          wishlistItems.clear();
          errorMessage.value = '';
          isLoading.value = false;
        }
      },
    );
  }

  void _listenToCatalog() {
    if (!Get.isRegistered<RealtimeService>()) return;
    _catalogWorker = ever<int>(
      Get.find<RealtimeService>().catalogRevision,
      (_) {
        _catalogDebounce?.cancel();
        _catalogDebounce = Timer(
          const Duration(milliseconds: 800),
          () => loadWishlist(silent: true),
        );
      },
    );
  }

  Future<void> loadWishlist({bool silent = false}) async {
    if (!_hasActiveSession) {
      if (!silent) isLoading.value = false;
      return;
    }
    if (!silent) isLoading.value = true;
    try {
      wishlistItems.assignAll(await _wishlistRepo.getWishlist());
      errorMessage.value = '';
    } catch (e) {
      debugPrint('WishlistController: load failed: $e');
      if (!_isUnauthorized(e)) {
        errorMessage.value = 'Failed to load your wishlist. Please try again.';
      }
    } finally {
      if (!silent) isLoading.value = false;
    }
  }

  Future<void> addToWishlist(String productId) async {
    _pending.add(productId);
    try {
      await _wishlistRepo.addToWishlist(productId);
      // Reload verified data instead of guessing the saved product shape.
      await loadWishlist(silent: true);
      showSafeSnackbar('Saved', 'Added to your wishlist');
    } catch (e) {
      debugPrint('WishlistController: add failed: $e');
      showSafeSnackbar(
        'Error',
        _isUnauthorized(e)
            ? 'Please sign in to save items to your wishlist.'
            : 'Failed to add to wishlist',
      );
    } finally {
      _pending.remove(productId);
    }
  }

  Future<void> removeFromWishlist(String productId) async {
    _pending.add(productId);
    try {
      await _wishlistRepo.removeFromWishlist(productId);
      wishlistItems.removeWhere((p) => p.id == productId);
      showSafeSnackbar('Removed', 'Item removed from wishlist');
    } catch (e) {
      debugPrint('WishlistController: remove failed: $e');
      showSafeSnackbar('Error', 'Failed to remove item');
    } finally {
      _pending.remove(productId);
    }
  }

  Future<void> toggleWishlist(String? productId) async {
    if (productId == null) return;
    if (isWishlisted(productId)) {
      await removeFromWishlist(productId);
    } else {
      await addToWishlist(productId);
    }
  }

  Future<void> moveToCart(String productId) async {
    try {
      await _cartRepo.addToCart(productId: productId, quantity: 1);
      await removeFromWishlist(productId);
      showSafeSnackbar('Moved', 'Item moved to cart');
    } catch (e) {
      debugPrint('WishlistController: move to cart failed: $e');
      showSafeSnackbar('Error', 'Failed to move to cart');
    }
  }

  void goToProductDetail(String productId) {
    // The detail route reads `productId`; keep the key consistent everywhere.
    Get.toNamed(AppRoutes.productDetail,
        arguments: {'productId': productId},
        parameters: {'productId': productId});
  }

  bool _isUnauthorized(Object error) =>
      error is DioException && error.response?.statusCode == 401;
}
