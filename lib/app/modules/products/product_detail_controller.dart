import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/utils/safe_snackbar.dart';
import '../../data/models/product_model.dart';
import '../../data/models/review_model.dart';
import '../../data/repositories/product_repository.dart';
import '../../data/repositories/review_repository.dart';
import '../../routes/app_routes.dart';
import '../../services/storage_service.dart';
import '../cart/cart_controller.dart';
import '../wishlist/wishlist_controller.dart';

class ProductDetailController extends GetxController {
  final ProductRepository _productRepo = ProductRepository();
  final ReviewRepository _reviewRepo = ReviewRepository();

  final RxBool isLoading = true.obs;
  final RxString errorMessage = ''.obs;
  final Rx<ProductModel?> product = Rx<ProductModel?>(null);
  final RxList<ReviewModel> reviews = <ReviewModel>[].obs;
  final Rx<ReviewStats?> reviewStats = Rx<ReviewStats?>(null);
  final RxList<ProductModel> relatedProducts = <ProductModel>[].obs;
  final Rx<PriceHistoryResult?> priceHistory = Rx<PriceHistoryResult?>(null);
  final RxInt selectedImageIndex = 0.obs;
  final PageController galleryPageController = PageController();
  final RxInt quantity = 1.obs;
  final Rx<VariantModel?> selectedVariant = Rx<VariantModel?>(null);
  final RxBool isAddingToCart = false.obs;
  final RxBool stockAlertSubscribed = false.obs;
  final RxBool isTogglingStockAlert = false.obs;

  String? _productId;

  CartController? get _cart =>
      Get.isRegistered<CartController>() ? Get.find<CartController>() : null;

  WishlistController? get _wishlist => Get.isRegistered<WishlistController>()
      ? Get.find<WishlistController>()
      : null;

  bool get isWishlisted => _wishlist?.isWishlisted(product.value?.id) ?? false;

  int get maxQuantity =>
      selectedVariant.value?.stock ?? product.value?.stock ?? 0;

  int get unitPrice => selectedVariant.value?.price != null &&
          selectedVariant.value!.price > 0
      ? selectedVariant.value!.price
      : product.value?.price ?? 0;

  static const String noProductMessage =
      'Open a product from the home page or search.';

  String? _resolveProductId() {
    final args = Get.arguments;
    final map = args is Map ? args : const <String, dynamic>{};
    String? id = (map['productId'] ?? map['id'])?.toString();
    if (id == null || id.isEmpty) {
      // Deep link / browser refresh: the id is kept in the URL query string.
      id = Get.parameters['productId'] ?? Get.parameters['id'];
    }
    if ((id == null || id.isEmpty) && Get.isRegistered<StorageService>()) {
      // Last fallback: the most recently viewed product.
      final recent = Get.find<StorageService>().recentlyViewedIds;
      if (recent.isNotEmpty) id = recent.first;
    }
    return (id != null && id.isNotEmpty) ? id : null;
  }

  @override
  void onInit() {
    super.onInit();
    _productId = _resolveProductId();
    if (_productId != null) {
      loadProduct(_productId!);
    } else {
      isLoading.value = false;
      errorMessage.value = noProductMessage;
    }
  }

  Future<void> loadProduct(String id) async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final loaded = await _productRepo.getProductById(id);
      product.value = loaded;
      _productId = loaded.id ?? id;
      selectedImageIndex.value = 0;
      quantity.value = 1;
      selectedVariant.value = loaded.variants.isEmpty
          ? null
          : loaded.variants.firstWhere(
              (v) => v.stock > 0,
              orElse: () => loaded.variants.first,
            );

      _recordRecentlyViewed(_productId!);
      _loadRelated(loaded);
      _loadPriceHistory(id);
      if (loaded.isInStock) {
        stockAlertSubscribed.value = false;
      } else {
        _loadStockAlertStatus(id);
      }
      await _loadReviews(id);
    } catch (e, stack) {
      debugPrint('ProductDetailController: load failed: $e\n$stack');
      errorMessage.value =
          'We could not load this product. Please check your connection and try again.';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _loadStockAlertStatus(String id) async {
    try {
      stockAlertSubscribed.value = await _productRepo.isStockAlertSubscribed(id);
    } catch (_) {
      stockAlertSubscribed.value = false;
    }
  }

  Future<void> toggleStockAlert() async {
    final id = product.value?.id;
    if (id == null || isTogglingStockAlert.value) return;
    isTogglingStockAlert.value = true;
    try {
      if (stockAlertSubscribed.value) {
        await _productRepo.unsubscribeStockAlert(id);
        stockAlertSubscribed.value = false;
        showSafeSnackbar('Alert removed',
            'You will no longer be notified about this product.');
      } else {
        await _productRepo.subscribeStockAlert(id);
        stockAlertSubscribed.value = true;
        showSafeSnackbar('Alert set',
            'We will notify you when this product is back in stock.');
      }
    } catch (e) {
      debugPrint('ProductDetailController: stock alert toggle failed: $e');
      showSafeSnackbar('Error', 'Could not update stock alert. Please try again.');
    } finally {
      isTogglingStockAlert.value = false;
    }
  }

  Future<void> _loadPriceHistory(String id) async {
    try {
      priceHistory.value = await _productRepo.getPriceHistory(id);
    } catch (e) {
      debugPrint('ProductDetailController: price history unavailable: $e');
    }
  }

  Future<void> _loadReviews(String id) async {
    try {
      final reviewResult = await _reviewRepo.getProductReviews(id, limit: 5);
      reviews.value = reviewResult['reviews'] as List<ReviewModel>;
      reviewStats.value = await _reviewRepo.getReviewStats(id);
    } catch (e) {
      debugPrint('ProductDetailController: reviews unavailable: $e');
    }
  }

  Future<void> _loadRelated(ProductModel loaded) async {
    final categoryId = loaded.category?.id;
    if (categoryId == null) return;
    try {
      final result = await _productRepo.getProducts(
        category: categoryId,
        limit: 8,
        sort: '-rating',
      );
      final products = result['products'] as List<ProductModel>;
      relatedProducts.assignAll(
        products.where((p) => p.id != loaded.id).take(6),
      );
    } catch (e) {
      debugPrint('ProductDetailController: related products failed: $e');
    }
  }

  void _recordRecentlyViewed(String id) {
    if (!Get.isRegistered<StorageService>()) return;
    Get.find<StorageService>().addRecentlyViewedId(id);
  }

  void selectImage(int index) => selectedImageIndex.value = index;

  void selectVariant(VariantModel variant) {
    selectedVariant.value = variant;
    quantity.value = 1;
    selectedImageIndex.value = 0;
    if (galleryPageController.hasClients) {
      galleryPageController.jumpToPage(0);
    }
  }

  @override
  void onClose() {
    galleryPageController.dispose();
    super.onClose();
  }

  void incrementQuantity() {
    if (quantity.value < maxQuantity) quantity.value++;
  }

  void decrementQuantity() {
    if (quantity.value > 1) quantity.value--;
  }

  Future<bool> addToCart() async {
    if (product.value?.id == null) return false;
    isAddingToCart.value = true;
    try {
      final cart = _cart;
      if (cart == null) return false;
      return await cart.addToCart(
        productId: product.value!.id!,
        quantity: quantity.value,
        variantId: selectedVariant.value?.id,
      );
    } finally {
      isAddingToCart.value = false;
    }
  }

  Future<void> buyNow() async {
    final added = await addToCart();
    if (added) Get.toNamed(AppRoutes.checkout);
  }

  Future<void> toggleWishlist() async {
    await _wishlist?.toggleWishlist(product.value?.id);
  }

  Future<void> retry() async {
    final id = (_productId != null && _productId!.isNotEmpty)
        ? _productId
        : _resolveProductId();
    if (id != null && id.isNotEmpty) {
      _productId = id;
      await loadProduct(id);
    } else {
      Get.offAllNamed(AppRoutes.home);
    }
  }
}
