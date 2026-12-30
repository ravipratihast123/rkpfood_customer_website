import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../data/models/product_model.dart';
import '../../data/repositories/product_repository.dart';
import '../../services/realtime_service.dart';

class ProductListingController extends GetxController {
  final ProductRepository _repo = ProductRepository();

  final RxBool isLoading = true.obs;
  final RxBool isLoadingMore = false.obs;
  final RxList<ProductModel> products = <ProductModel>[].obs;
  final RxInt currentPage = 1.obs;
  final RxBool hasMore = true.obs;
  final RxString sortBy = 'relevance'.obs;
  final RxString errorMessage = ''.obs;
  final RxInt totalCount = 0.obs;

  // Filters (prices in paise, matching the API contract)
  final RxInt minPrice = 0.obs;
  final RxInt maxPrice = 0.obs;
  final RxDouble minRating = 0.0.obs;
  final RxBool inStockOnly = false.obs;

  // Dynamic category attribute filters
  final RxList<Map<String, dynamic>> filterAttributes =
      <Map<String, dynamic>>[].obs;
  final RxMap<String, List<String>> optionFilters =
      <String, List<String>>{}.obs;
  final RxMap<String, Map<String, String>> rangeFilters =
      <String, Map<String, String>>{}.obs;
  final RxBool isLoadingFilters = false.obs;

  String? categoryId, subcategoryId, brandId, sellerId, searchQuery;
  String title = 'Products';

  Worker? _catalogWorker;
  Timer? _catalogDebounce;

  bool get hasActiveFilters =>
      minPrice.value > 0 ||
      maxPrice.value > 0 ||
      minRating.value > 0 ||
      inStockOnly.value ||
      optionFilters.values.any((v) => v.isNotEmpty) ||
      rangeFilters.values.any((r) =>
          (r['min'] ?? '').trim().isNotEmpty ||
          (r['max'] ?? '').trim().isNotEmpty);

  @override
  void onInit() {
    super.onInit();
    final rawArgs = Get.arguments;
    final args = rawArgs is Map
        ? Map<String, dynamic>.from(rawArgs)
        : <String, dynamic>{};
    // Named navigation passes arguments. A browser URL or refresh passes query
    // parameters instead (for example /products?categoryId=...&sort=-price).
    String? param(String key) {
      final value = args[key] ?? Get.parameters[key];
      final text = value?.toString().trim();
      return (text == null || text.isEmpty) ? null : text;
    }

    categoryId = param('categoryId');
    subcategoryId = param('subcategoryId');
    brandId = param('brandId');
    sellerId = param('sellerId');
    searchQuery = param('search');
    title = param('title') ?? 'Products';
    sortBy.value = param('sort') ?? 'relevance';
    _listenToCatalog();
    loadFilterAttributes();
    loadProducts();
  }

  /// Loads filterable attributes configured by the admin for this category.
  Future<void> loadFilterAttributes() async {
    if (categoryId == null || categoryId!.isEmpty) {
      filterAttributes.clear();
      return;
    }
    isLoadingFilters.value = true;
    try {
      final attrs = await _repo.getCategoryFilters(
        categoryId!,
        subcategoryId: subcategoryId,
      );
      filterAttributes.value = attrs
          .where((a) => (a['key'] ?? '').toString().isNotEmpty)
          .toList();
    } finally {
      isLoadingFilters.value = false;
    }
  }

  Map<String, String> _buildAttributeQuery() {
    final params = <String, String>{};
    optionFilters.forEach((key, values) {
      if (values.isNotEmpty) params['attr_$key'] = values.join(',');
    });
    rangeFilters.forEach((key, range) {
      final min = (range['min'] ?? '').trim();
      final max = (range['max'] ?? '').trim();
      if (min.isNotEmpty) params['attr_${key}_min'] = min;
      if (max.isNotEmpty) params['attr_${key}_max'] = max;
    });
    return params;
  }

  @override
  void onClose() {
    _catalogDebounce?.cancel();
    _catalogWorker?.dispose();
    super.onClose();
  }

  /// A newly approved/updated product must show up in the open listing without
  /// leaving the screen. Filters and sort are preserved; page resets to 1 so
  /// pagination stays consistent.
  void _listenToCatalog() {
    if (!Get.isRegistered<RealtimeService>()) return;
    _catalogWorker = ever<int>(
      Get.find<RealtimeService>().catalogRevision,
      (_) {
        _catalogDebounce?.cancel();
        _catalogDebounce = Timer(
          const Duration(milliseconds: 600),
          () => loadProducts(refresh: true),
        );
      },
    );
  }

  Future<void> loadProducts({bool refresh = false}) async {
    if (refresh) {
      currentPage.value = 1;
      hasMore.value = true;
    }
    isLoading.value = refresh || currentPage.value == 1;
    try {
      final result = await _repo.getProducts(
        page: currentPage.value,
        limit: 20,
        category: categoryId,
        subcategory: subcategoryId,
        brand: brandId,
        seller: sellerId,
        sort: sortBy.value == 'relevance' ? null : sortBy.value,
        search: searchQuery,
        minPrice: minPrice.value > 0 ? minPrice.value : null,
        maxPrice: maxPrice.value > 0 ? maxPrice.value : null,
        minRating: minRating.value > 0 ? minRating.value : null,
        inStock: inStockOnly.value ? true : null,
        attributeFilters: _buildAttributeQuery(),
      );
      final newProducts = result['products'] as List<ProductModel>;
      if (refresh || currentPage.value == 1) {
        products.assignAll(newProducts);
      } else {
        // Guard against a product arriving twice (re-approval, socket refresh
        // racing a manual load) which would duplicate the card.
        final existingIds = products.map((p) => p.id).toSet();
        products.addAll(newProducts.where((p) => !existingIds.contains(p.id)));
      }
      final pagination = result['pagination'];
      totalCount.value =
          (pagination is Map ? pagination['total'] as int? : null) ??
              products.length;
      hasMore.value = pagination != null && pagination['hasNextPage'] == true;
      errorMessage.value = '';
    } catch (e, stack) {
      debugPrint('ProductListingController: failed to load products: $e\n$stack');
      errorMessage.value = 'Failed to load products. Please try again.';
    } finally {
      isLoading.value = false;
      isLoadingMore.value = false;
    }
  }

  Future<void> loadMore() async {
    if (isLoadingMore.value || !hasMore.value || isLoading.value) return;
    isLoadingMore.value = true;
    currentPage.value++;
    await loadProducts();
  }

  void changeSort(String sort) {
    if (sortBy.value == sort) return;
    sortBy.value = sort;
    loadProducts(refresh: true);
  }

  void applyFilters({
    int? minPricePaise,
    int? maxPricePaise,
    double? rating,
    bool? inStock,
    Map<String, List<String>>? options,
    Map<String, Map<String, String>>? ranges,
  }) {
    minPrice.value = minPricePaise ?? 0;
    maxPrice.value = maxPricePaise ?? 0;
    minRating.value = rating ?? 0;
    inStockOnly.value = inStock ?? false;
    optionFilters.clear();
    if (options != null) {
      options.forEach((key, values) {
        if (values.isNotEmpty) optionFilters[key] = List<String>.from(values);
      });
    }
    rangeFilters.clear();
    if (ranges != null) {
      ranges.forEach((key, range) {
        final min = (range['min'] ?? '').trim();
        final max = (range['max'] ?? '').trim();
        if (min.isNotEmpty || max.isNotEmpty) {
          rangeFilters[key] = Map<String, String>.from(range);
        }
      });
    }
    loadProducts(refresh: true);
  }

  void resetFilters() {
    minPrice.value = 0;
    maxPrice.value = 0;
    minRating.value = 0;
    inStockOnly.value = false;
    optionFilters.clear();
    rangeFilters.clear();
    loadProducts(refresh: true);
  }

  Future<void> onRefresh() async {
    await loadProducts(refresh: true);
  }
}
