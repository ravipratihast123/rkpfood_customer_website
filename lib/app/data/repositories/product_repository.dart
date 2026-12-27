import 'package:get/get.dart';
import '../../services/api_client.dart';
import '../../core/constants/api_constants.dart';
import '../models/product_model.dart';

class ProductRepository {
  final ApiClient _api = Get.find<ApiClient>();

  Future<Map<String, dynamic>> getProducts({
    int page = 1, int limit = 20,
    String? category, String? subcategory, String? brand, String? seller,
    int? minPrice, int? maxPrice, double? minRating,
    String? sort, String? search, bool? inStock,
    Map<String, String>? attributeFilters,
  }) async {
    final params = <String, dynamic>{'page': page, 'limit': limit};
    if (attributeFilters != null) {
      attributeFilters.forEach((key, value) {
        if (value.trim().isNotEmpty) params[key] = value.trim();
      });
    }
    if (category != null) params['category'] = category;
    if (subcategory != null) params['subcategory'] = subcategory;
    if (brand != null) params['brand'] = brand;
    if (seller != null) params['seller'] = seller;
    if (minPrice != null) params['minPrice'] = minPrice;
    if (maxPrice != null) params['maxPrice'] = maxPrice;
    if (minRating != null) params['minRating'] = minRating;
    if (sort != null) params['sort'] = sort;
    if (search != null) params['search'] = search;
    if (inStock != null) params['inStock'] = inStock;

    final response = await _api.get(ApiConstants.products, queryParameters: params);
    final data = response.data;
    final products = (data['data'] as List?)?.map((e) => ProductModel.fromJson(e)).toList() ?? [];
    return {'products': products, 'pagination': data['pagination']};
  }

  Future<ProductModel> getProductById(String id) async {
    final response = await _api.get('${ApiConstants.products}/$id');
    return ProductModel.fromJson(response.data['data']);
  }

  Future<bool> isStockAlertSubscribed(String id) async {
    final response = await _api.get(ApiConstants.stockAlert(id));
    final data = response.data['data'];
    return data is Map && data['subscribed'] == true;
  }

  Future<void> subscribeStockAlert(String id) async {
    await _api.post(ApiConstants.stockAlert(id));
  }

  Future<void> unsubscribeStockAlert(String id) async {
    await _api.delete(ApiConstants.stockAlert(id));
  }

  Future<List<ProductModel>> compareProducts(List<String> ids) async {
    if (ids.isEmpty) return const [];
    final response = await _api.get(
      ApiConstants.compareProducts,
      queryParameters: {'ids': ids.join(',')},
    );
    final data = response.data['data'] as List? ?? const [];
    return data
        .map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
  }

  Future<PriceHistoryResult> getPriceHistory(String id, {int limit = 30}) async {
    final response = await _api.get(
      ApiConstants.productPriceHistory(id),
      queryParameters: {'limit': limit},
    );
    final data = Map<String, dynamic>.from(response.data['data'] ?? const {});
    final rawList = data['history'] as List? ?? const [];
    return PriceHistoryResult(
      currentPrice: (data['currentPrice'] as num?)?.toInt() ?? 0,
      currentCompareAtPrice: (data['currentCompareAtPrice'] as num?)?.toInt(),
      history: rawList
          .map((e) => PricePoint.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }

  /// Filter configuration for a category: active filterable attributes with
  /// option counts and numeric ranges.
  Future<List<Map<String, dynamic>>> getCategoryFilters(
    String categoryId, {
    String? subcategoryId,
  }) async {
    try {
      final response = await _api.get(
        ApiConstants.categoryFilters(categoryId),
        queryParameters: {
          if (subcategoryId != null && subcategoryId.isNotEmpty)
            'subcategory': subcategoryId,
        },
      );
      final data = response.data['data'];
      final list = data is Map ? (data['attributes'] as List? ?? const []) : (data as List? ?? const []);
      return list
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<Map<String, dynamic>> searchProducts(String query, {int page = 1, int limit = 20}) async {
    final response = await _api.get(ApiConstants.searchProducts, queryParameters: {'q': query, 'page': page, 'limit': limit});
    final data = response.data;
    final products = (data['data'] as List?)?.map((e) => ProductModel.fromJson(e)).toList() ?? [];
    return {'products': products, 'pagination': data['pagination']};
  }
}
