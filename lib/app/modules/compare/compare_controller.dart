import 'package:get/get.dart';

import '../../core/utils/safe_snackbar.dart';
import '../../data/models/product_model.dart';
import '../../data/repositories/product_repository.dart';
import '../../services/storage_service.dart';

/// Holds the products selected for side-by-side comparison (max 4).
/// Selection is persisted locally and products are always re-fetched from the
/// backend so prices and stock are current.
class CompareController extends GetxController {
  CompareController({ProductRepository? repo})
      : _repo = repo ?? ProductRepository();

  final ProductRepository _repo;
  static const int maxItems = 4;

  final RxList<String> selectedIds = <String>[].obs;
  final RxList<ProductModel> products = <ProductModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxString errorMessage = ''.obs;

  StorageService? get _storage =>
      Get.isRegistered<StorageService>() ? Get.find<StorageService>() : null;

  @override
  void onInit() {
    super.onInit();
    selectedIds.assignAll(_storage?.compareIds ?? const []);
    if (selectedIds.isNotEmpty) load();
  }

  bool isSelected(String? id) => id != null && selectedIds.contains(id);
  bool get isFull => selectedIds.length >= maxItems;

  Future<bool> toggle(String? productId) async {
    if (productId == null || productId.isEmpty) return false;
    if (selectedIds.contains(productId)) {
      selectedIds.remove(productId);
    } else {
      if (selectedIds.length >= maxItems) {
        showSafeSnackbar('Compare limit', 'You can compare up to $maxItems products.');
        return false;
      }
      selectedIds.add(productId);
    }
    _storage?.setCompareIds(selectedIds.toList());
    await load();
    return true;
  }

  Future<void> remove(String productId) async {
    selectedIds.remove(productId);
    _storage?.setCompareIds(selectedIds.toList());
    products.removeWhere((p) => p.id == productId);
    if (selectedIds.isNotEmpty) await load();
  }

  Future<void> clear() async {
    selectedIds.clear();
    products.clear();
    errorMessage.value = '';
    _storage?.clearCompare();
  }

  Future<void> load() async {
    if (selectedIds.isEmpty) {
      products.clear();
      errorMessage.value = '';
      return;
    }
    isLoading.value = true;
    errorMessage.value = '';
    try {
      products.assignAll(await _repo.compareProducts(selectedIds.toList()));
    } catch (e) {
      errorMessage.value =
          'Could not load products for comparison. Please try again.';
    } finally {
      isLoading.value = false;
    }
  }
}
