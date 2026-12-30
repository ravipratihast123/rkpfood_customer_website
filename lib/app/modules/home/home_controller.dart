import 'dart:async';

import 'package:dio/dio.dart' show DioException, DioExceptionType;
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../data/models/address_model.dart';
import '../../data/models/banner_model.dart';
import '../../data/models/category_model.dart';
import '../../data/models/product_model.dart';
import '../../data/repositories/address_repository.dart';
import '../../data/repositories/banner_repository.dart';
import '../../data/repositories/category_repository.dart';
import '../../data/repositories/product_repository.dart';
import '../../services/connectivity_service.dart';
import '../../services/session_manager.dart' show SessionManager;
import '../../services/realtime_service.dart';
import '../../services/storage_service.dart';

class HomeController extends GetxController with WidgetsBindingObserver {
  HomeController({
    ProductRepository? productRepo,
    CategoryRepository? categoryRepo,
    AddressRepository? addressRepo,
    BannerRepository? bannerRepo,
  })  : _productRepo = productRepo ?? ProductRepository(),
        _categoryRepo = categoryRepo ?? CategoryRepository(),
        _addressRepo = addressRepo ?? AddressRepository(),
        _bannerRepo = bannerRepo ?? BannerRepository();

  final ProductRepository _productRepo;
  final CategoryRepository _categoryRepo;
  final AddressRepository _addressRepo;
  final BannerRepository _bannerRepo;

  final RxBool isLoading = true.obs;
  final RxBool hasError = false.obs;
  final RxBool hasNoContent = false.obs;
  final RxBool hasPartialError = false.obs;
  final RxString errorMessage = ''.obs;

  final RxList<BannerModel> banners = <BannerModel>[].obs;
  final RxList<CategoryModel> categories = <CategoryModel>[].obs;
  final RxList<ProductModel> featuredProducts = <ProductModel>[].obs;
  final RxList<ProductModel> newArrivals = <ProductModel>[].obs;
  final RxList<ProductModel> popularProducts = <ProductModel>[].obs;
  final RxList<ProductModel> recentlyViewed = <ProductModel>[].obs;

  final RxString deliveryLabel = 'Select delivery location'.obs;
  final Rx<String?> deliveryAddressId = Rx<String?>(null);

  Worker? _catalogWorker;
  Timer? _catalogDebounce;
  Worker? _bannerWorker;
  Timer? _bannerDebounce;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _listenToCatalog();
    _listenToBanners();
    loadHomeData();
    loadDeliveryAddress();
    loadRecentlyViewed();
  }

  /// Re-fetch verified data whenever the backend publishes a catalogue change
  /// (product approved/updated/deleted by a seller or an admin).
  void _listenToCatalog() {
    if (!Get.isRegistered<RealtimeService>()) return;
    _catalogWorker = ever<int>(
      Get.find<RealtimeService>().catalogRevision,
      (_) {
        _catalogDebounce?.cancel();
        _catalogDebounce =
            Timer(const Duration(milliseconds: 600), refreshSilently);
      },
    );
  }

  /// Re-fetch banners when the admin creates, edits, publishes, unpublishes
  /// or deletes a banner. The socket event is only a signal; data comes from
  /// the REST API so removed or expired banners disappear on refresh.
  void _listenToBanners() {
    if (!Get.isRegistered<RealtimeService>()) return;
    _bannerWorker = ever<int>(
      Get.find<RealtimeService>().bannerRevision,
      (_) {
        _bannerDebounce?.cancel();
        _bannerDebounce =
            Timer(const Duration(milliseconds: 400), refreshBanners);
      },
    );
  }

  /// Reloads only the banners. Keeps the current banners if the request fails
  /// (for example while the network is down).
  Future<void> refreshBanners() async {
    try {
      banners.value = await _bannerRepo.getHomeBanners();
    } catch (e) {
      debugPrint('HomeController: banner refresh failed: $e');
    }
  }

  @override
  void onClose() {
    _catalogDebounce?.cancel();
    _catalogWorker?.dispose();
    _bannerDebounce?.cancel();
    _bannerWorker?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      refreshSilently();
    }
  }

  /// Products with an active discount, strongest first. Purely a view over the
  /// real product lists already fetched from the backend.
  List<ProductModel> get dealProducts {
    final seen = <String>{};
    final all = <ProductModel>[
      ...featuredProducts,
      ...popularProducts,
      ...newArrivals,
    ];
    final deals = all.where((p) => p.hasDiscount && p.isInStock).toList()
      ..sort((a, b) => b.discountPercentage.compareTo(a.discountPercentage));

    final unique = <ProductModel>[];
    for (final product in deals) {
      if (product.id == null || !seen.add(product.id!)) continue;
      unique.add(product);
      if (unique.length >= 10) break;
    }
    return unique;
  }

  /// Brand chips built from the products that are actually on the home screen.
  List<BrandInfo> get featuredBrands {
    final seen = <String>{};
    final brands = <BrandInfo>[];
    for (final product in [
      ...featuredProducts,
      ...popularProducts,
      ...newArrivals,
    ]) {
      final brand = product.brand;
      if (brand?.name == null || brand!.name!.trim().isEmpty) continue;
      if (!seen.add(brand.name!.toLowerCase())) continue;
      brands.add(brand);
      if (brands.length >= 8) break;
    }
    return brands;
  }

  Future<void> loadHomeData({bool silent = false}) async {
    if (!silent) {
      isLoading.value = true;
      hasError.value = false;
      hasNoContent.value = false;
      hasPartialError.value = false;
      errorMessage.value = '';
    }

    // Each section loads independently so one failing endpoint does not hide
    // the rest of the home screen.
    final failures = <String, Object>{};

    Future<void> loadSection(String section, Future<void> Function() action) async {
      try {
        await action();
      } catch (e, stack) {
        failures[section] = e;
        debugPrint('HomeController: failed to load $section: $e\n$stack');
      }
    }

    await Future.wait([
      loadSection('banners', () async {
        banners.value = await _bannerRepo.getHomeBanners();
      }),
      loadSection('categories', () async {
        categories.value = await _categoryRepo.getCategories();
      }),
      loadSection('featured products', () async {
        featuredProducts.value = await _fetchProducts('featured');
      }),
      loadSection('new arrivals', () async {
        newArrivals.value = await _fetchProducts('-createdAt');
      }),
      loadSection('trending products', () async {
        popularProducts.value = await _fetchProducts('-rating');
      }),
    ]);

    final hasAnyContent = categories.isNotEmpty ||
        featuredProducts.isNotEmpty ||
        newArrivals.isNotEmpty ||
        popularProducts.isNotEmpty;

    hasNoContent.value = failures.isEmpty && !hasAnyContent;

    if (failures.isNotEmpty && !hasAnyContent) {
      hasError.value = true;
      errorMessage.value = await _describeFailure(failures);
    } else if (!silent) {
      hasError.value = false;
      hasPartialError.value = failures.isNotEmpty;
    }

    if (!silent) {
      isLoading.value = false;
    }
  }

  Future<List<ProductModel>> _fetchProducts(String sort) async {
    final result = await _productRepo.getProducts(limit: 12, sort: sort);
    final products = result['products'];
    return products is List<ProductModel> ? products : <ProductModel>[];
  }

  Future<void> loadDeliveryAddress() async {
    // A signed-out visitor (for example the website home page) has no
    // addresses. Calling the API without a session returns 401 and triggers a
    // forced logout redirect, so skip the lookup instead.
    if (Get.isRegistered<SessionManager>() &&
        !Get.find<SessionManager>().hasActiveSession) {
      deliveryLabel.value = 'Select delivery location';
      deliveryAddressId.value = null;
      return;
    }
    try {
      final addresses = await _addressRepo.getAddresses();
      if (addresses.isEmpty) {
        deliveryLabel.value = 'Select delivery location';
        deliveryAddressId.value = null;
        return;
      }
      final address = addresses.firstWhereOrNull((a) => a.isDefault) ??
          addresses.first;
      deliveryAddressId.value = address.id;
      deliveryLabel.value = _shortAddress(address);
    } catch (e) {
      debugPrint('HomeController: address lookup skipped: $e');
    }
  }

  String _shortAddress(AddressModel address) {
    final parts = <String>[
      if ((address.city ?? '').trim().isNotEmpty) address.city!.trim(),
      if ((address.state ?? '').trim().isNotEmpty) address.state!.trim(),
      if ((address.pincode ?? '').trim().isNotEmpty) address.pincode!.trim(),
    ];
    if (parts.isEmpty) return 'Home';
    return parts.join(', ');
  }

  /// Recently viewed products are loaded again from the API so prices and
  /// stock are always current.
  Future<void> loadRecentlyViewed() async {
    if (!Get.isRegistered<StorageService>()) return;
    final ids = Get.find<StorageService>().recentlyViewedIds.take(8).toList();
    if (ids.isEmpty) {
      recentlyViewed.clear();
      return;
    }

    final loaded = await Future.wait(
      ids.map((id) async {
        try {
          return await _productRepo.getProductById(id);
        } catch (_) {
          return null;
        }
      }),
    );

    recentlyViewed.assignAll(
      loaded.whereType<ProductModel>().toList(),
    );
  }

  Future<String> _describeFailure(Map<String, Object> failures) async {
    final offline = Get.isRegistered<ConnectivityService>() &&
        !Get.find<ConnectivityService>().isConnected.value;
    if (offline) {
      return 'No internet connection. Check your network and try again.';
    }

    final firstError = failures.values.first;
    if (firstError is DioException) {
      final statusCode = firstError.response?.statusCode;
      switch (firstError.type) {
        case DioExceptionType.connectionTimeout:
        case DioExceptionType.sendTimeout:
        case DioExceptionType.receiveTimeout:
        case DioExceptionType.connectionError:
          return 'Unable to reach the server. Please check your connection and try again.';
        case DioExceptionType.badResponse:
          if (statusCode == 401) {
            return 'Your session has expired. Please log in again.';
          }
          if (statusCode == 403) {
            return 'You do not have permission to view this content.';
          }
          if (statusCode != null && statusCode >= 500) {
            return 'The server is temporarily unavailable. Please try again shortly.';
          }
          break;
        case DioExceptionType.transformTimeout:
        case DioExceptionType.cancel:
        case DioExceptionType.badCertificate:
        case DioExceptionType.unknown:
          break;
      }
    }

    if (failures.length == 1) {
      final section = failures.keys.first;
      if (section == 'categories') {
        return 'Failed to load categories. Please try again.';
      }
      return 'Failed to load products. Please try again.';
    }
    return 'Failed to load home data. Please try again.';
  }

  Future<void> refreshSilently() => loadHomeData(silent: true);

  Future<void> onRefresh() async {
    await Future.wait([
      loadHomeData(),
      loadDeliveryAddress(),
      loadRecentlyViewed(),
    ]);
  }
}
