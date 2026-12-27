import 'package:get/get.dart';
import '../../services/api_client.dart';
import '../../core/constants/api_constants.dart';
import '../models/category_model.dart';

class CategoryRepository {
  final ApiClient _api = Get.find<ApiClient>();

  Future<List<CategoryModel>> getCategories() async {
    final response = await _api.get(ApiConstants.categories);
    return (response.data['data'] as List?)?.map((e) => CategoryModel.fromJson(e)).toList() ?? [];
  }

  Future<CategoryModel> getCategoryById(String id) async {
    final response = await _api.get('${ApiConstants.categories}/$id');
    return CategoryModel.fromJson(response.data['data']);
  }

  Future<List<SubcategoryModel>> getSubcategoriesByCategory(String categoryId) async {
    final response = await _api.get('${ApiConstants.subcategories}/category/$categoryId');
    return (response.data['data'] as List?)?.map((e) => SubcategoryModel.fromJson(e)).toList() ?? [];
  }
}
