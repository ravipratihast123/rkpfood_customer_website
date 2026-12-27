import 'dart:async';

import 'package:dio/dio.dart' show DioException;
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../core/utils/safe_snackbar.dart';
import '../../data/models/cart_model.dart';
import '../../data/repositories/cart_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/realtime_service.dart';
import '../../services/session_manager.dart' show SessionManager, SessionStatus;

/// App-wide cart state.
///
/// Registered permanently in [InitialBinding] so the product cards, the bottom
/// navigation badge and the cart screen all read the same instance.
class CartController extends GetxController with WidgetsBindingObserver {
  final CartRepository _repo = CartRepository();

  final RxBool isLoading = true.obs;
  final Rx<CartModel?> cart = Rx<CartModel?>(null);
  final RxBool isUpdating = false.obs;
  final RxString errorMessage = ''.obs;
  final RxSet<String> _pending = <String>{}.obs;

  Worker? _catalogWorker;
  Worker? _sessionWorker;
  Timer? _catalogDebounce;
  int get itemCount => cart.value?.totalItems ?? 0;

  bool isPending(String? productId) =>
      productId != null && _pending.contains(productId);

  /// Quantity of [productId] already in the cart (all variants combined).
  int quantityOf(String? productId) {
    if (productId == null) return 0;
    return cart.value?.items
            .where((item) => item.productId == productId)
            .fold<int>(0, (sum, item) => sum + item.quantity) ??
        0;
  }

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _listenToCatalog();
    _listenToSession();
    // Load only when a session exists; the session listener loads the cart
    // after sign-in and clears it after sign-out.
    if (_hasActiveSession) {
      loadCart();
    } else {
      isLoading.value = false;
    }
  }

  bool get _hasActiveSession =>
      Get.isRegistered<SessionManager>() &&
      Get.find<SessionManager>().hasActiveSession;

  @override
  void onClose() {
    _catalogDebounce?.cancel();
    _catalogWorker?.dispose();
    _sessionWorker?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) loadCart(silent: true);
  }

  /// Stock and price changes published by the backend must be reflected in the
  /// cart, so re-fetch verified data whenever the catalogue changes.
  void _listenToSession() {
    if (!Get.isRegistered<SessionManager>()) return;
    _sessionWorker = ever<SessionStatus>(
      Get.find<SessionManager>().status,
      (status) {
        if (status == SessionStatus.authenticated ||
            status == SessionStatus.offlineCached) {
          loadCart(silent: true);
        } else if (status == SessionStatus.unauthenticated) {
          cart.value = null;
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
        _catalogDebounce =
            Timer(const Duration(milliseconds: 800), () => loadCart(silent: true));
      },
    );
  }

  Future<void> loadCart({bool silent = false}) async {
    if (!_hasActiveSession) {
      if (!silent) isLoading.value = false;
      return;
    }
    if (!silent) isLoading.value = true;
    try {
      cart.value = await _repo.getCart();
      errorMessage.value = '';
    } catch (e) {
      debugPrint('CartController: load failed: $e');
      // A signed-out visitor has no cart; that is not an error state.
      if (!_isUnauthorized(e)) {
        errorMessage.value = 'Failed to load your cart. Please try again.';
      }
    } finally {
      if (!silent) isLoading.value = false;
    }
  }

  Future<bool> addToCart({
    required String productId,
    int quantity = 1,
    String? variantId,
  }) async {
    _pending.add(productId);
    try {
      cart.value = await _repo.addToCart(
        productId: productId,
        quantity: quantity,
        variantId: variantId,
      );
      errorMessage.value = '';
      showSafeSnackbar('Added to cart', 'Item added to your cart');
      return true;
    } catch (e) {
      debugPrint('CartController: add failed: $e');
      showSafeSnackbar(
        'Could not add item',
        _isUnauthorized(e)
            ? 'Please sign in to add items to your cart.'
            : _message(e, 'Failed to add item to cart. Please try again.'),
      );
      return false;
    } finally {
      _pending.remove(productId);
    }
  }

  Future<void> updateQuantity(
    String productId,
    int quantity, {
    String? variantId,
  }) async {
    if (quantity < 1) {
      await removeItem(productId, variantId: variantId);
      return;
    }
    _pending.add(productId);
    try {
      cart.value = await _repo.updateCartItem(
        productId: productId,
        quantity: quantity,
        variantId: variantId,
      );
    } catch (e) {
      debugPrint('CartController: update failed: $e');
      showSafeSnackbar('Error', 'Failed to update cart');
    } finally {
      _pending.remove(productId);
    }
  }

  Future<void> removeItem(String productId, {String? variantId}) async {
    _pending.add(productId);
    try {
      cart.value = await _repo.removeFromCart(
        productId: productId,
        variantId: variantId,
      );
      showSafeSnackbar('Removed', 'Item removed from cart');
    } catch (e) {
      debugPrint('CartController: remove failed: $e');
      showSafeSnackbar('Error', 'Failed to remove item');
    } finally {
      _pending.remove(productId);
    }
  }

  Future<void> saveForLater(String itemId) async {
    if (itemId.isEmpty) return;
    try {
      cart.value = await _repo.saveForLater(itemId);
      showSafeSnackbar('Saved for later', 'Item moved to Saved for later');
    } catch (e) {
      debugPrint('CartController: save for later failed: $e');
      showSafeSnackbar('Error', _message(e, 'Failed to save item for later'));
    }
  }

  Future<void> moveToCart(String itemId) async {
    if (itemId.isEmpty) return;
    try {
      cart.value = await _repo.moveToCart(itemId);
      showSafeSnackbar('Moved to cart', 'Item moved back to your cart');
    } catch (e) {
      debugPrint('CartController: move to cart failed: $e');
      showSafeSnackbar('Error', _message(e, 'Failed to move item to cart'));
    }
  }

  Future<void> removeSavedItem(String itemId) async {
    if (itemId.isEmpty) return;
    try {
      cart.value = await _repo.removeSavedItem(itemId);
      showSafeSnackbar('Removed', 'Saved item removed');
    } catch (e) {
      debugPrint('CartController: remove saved failed: $e');
      showSafeSnackbar('Error', 'Failed to remove saved item');
    }
  }

  Future<void> clearCart() async {
    try {
      await _repo.clearCart();
      cart.value = CartModel();
      showSafeSnackbar('Cleared', 'Cart cleared');
    } catch (e) {
      debugPrint('CartController: clear failed: $e');
      showSafeSnackbar('Error', 'Failed to clear cart');
    }
  }

  void proceedToCheckout() {
    if (itemCount == 0) return;
    Get.toNamed(AppRoutes.checkout);
  }

  bool _isUnauthorized(Object error) =>
      error is DioException && error.response?.statusCode == 401;

  String _message(Object error, String fallback) {
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map && data['message'] is String) {
        return data['message'] as String;
      }
    }
    return fallback;
  }
}
