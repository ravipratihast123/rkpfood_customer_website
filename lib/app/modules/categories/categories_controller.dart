import 'package:get/get.dart';
import '../../data/models/category_model.dart';
import '../../data/repositories/category_repository.dart';

class CategoriesController extends GetxController {
  final CategoryRepository _repo = CategoryRepository();
  final RxBool isLoading = true.obs;
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final RxList<SubcategoryModel> subcategories = <SubcategoryModel>[].obs;
  final Rx<CategoryModel?> selectedCategory = Rx<CategoryModel?>(null);

  @override
  void onInit() { super.onInit(); loadCategories(); }

  Future<void> loadCategories() async {
    isLoading.value = true;
    try {
      categories.value = await _repo.getCategories();
      if (categories.isNotEmpty) selectCategory(categories.first);
    } catch (_) {} finally { isLoading.value = false; }
  }

  Future<void> selectCategory(CategoryModel category) async {
    selectedCategory.value = category;
    try {
      subcategories.value = await _repo.getSubcategoriesByCategory(category.id!);
    } catch (_) { subcategories.clear(); }
  }
}
