import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../data/models/category_model.dart';
import '../../../data/repositories/category_repository.dart';

/// Shared state for the Flutter Web website chrome (header, mega menu, search).
/// It reads categories from the existing [CategoryRepository] API.
class WebShellController extends GetxController {
  final CategoryRepository _repo = CategoryRepository();

  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final RxBool isLoadingCategories = true.obs;
  final RxBool hasCategoryError = false.obs;
  final TextEditingController searchController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    loadCategories();
  }

  @override
  void onClose() {
    searchController.dispose();
    super.onClose();
  }

  Future<void> loadCategories() async {
    isLoadingCategories.value = true;
    hasCategoryError.value = false;
    try {
      categories.value = await _repo.getCategories();
    } catch (_) {
      hasCategoryError.value = true;
    } finally {
      isLoadingCategories.value = false;
    }
  }

  void submitSearch(String raw) {
    final query = raw.trim();
    if (query.isEmpty) return;
    searchController.clear();
    Get.toNamed('/products?search=${Uri.encodeQueryComponent(query)}'
        '&title=${Uri.encodeQueryComponent('Search: $query')}');
  }

  void openCategory(CategoryModel category, {SubcategoryModel? subcategory}) {
    final params = <String, String>{
      'title': subcategory?.name ?? category.name ?? 'Products',
      if (category.id != null) 'categoryId': category.id!,
      if (subcategory?.id != null) 'subcategoryId': subcategory!.id!,
    };
    final query = params.entries
        .map((e) =>
            '${e.key}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');
    Get.toNamed('/products?$query');
  }
}
