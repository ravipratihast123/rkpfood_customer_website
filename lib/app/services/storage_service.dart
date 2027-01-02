import 'package:get_storage/get_storage.dart';
import 'package:get/get.dart';
import '../core/constants/app_constants.dart';
import 'secure_storage_service.dart';

class StorageService extends GetxService {
  final _box = GetStorage();

  SecureStorageService get _secure {
    if (Get.isRegistered<SecureStorageService>()) {
      return Get.find<SecureStorageService>();
    }
    return Get.put(SecureStorageService(), permanent: true);
  }

  @override
  void onInit() {
    super.onInit();
    // Ensure any legacy plaintext tokens in GetStorage are cleared
    _box.remove(AppConstants.tokenKey);
    _box.remove(AppConstants.refreshTokenKey);
    darkMode.value = _box.read(AppConstants.darkModeKey) ?? false;
    ever<bool>(darkMode, (value) {
      _box.write(AppConstants.darkModeKey, value);
    });
  }

  // Dark mode. [darkMode] is reactive so the app theme can follow it.
  final RxBool darkMode = false.obs;

  bool get isDarkMode => darkMode.value;
  set isDarkMode(bool value) => darkMode.value = value;

  // Onboarding
  bool get isOnboardingComplete => _box.read(AppConstants.onboardingKey) ?? false;
  set isOnboardingComplete(bool value) => _box.write(AppConstants.onboardingKey, value);

  // Sensitive Tokens — always stored encrypted via SecureStorageService
  Future<String?> getToken() => _secure.getAccessToken();
  Future<void> setToken(String token) => _secure.setAccessToken(token);
  Future<void> removeToken() => _secure.removeAccessToken();

  Future<String?> getRefreshToken() => _secure.getRefreshToken();
  Future<void> setRefreshToken(String token) => _secure.setRefreshToken(token);
  Future<void> removeRefreshToken() => _secure.removeRefreshToken();

  Future<String?> getSessionId() => _secure.getSessionId();
  Future<void> setSessionId(String sessionId) => _secure.setSessionId(sessionId);
  Future<void> removeSessionId() => _secure.removeSessionId();

  Future<Map<String, dynamic>?> getSessionMetadata() => _secure.getSessionMetadata();
  Future<void> setSessionMetadata(Map<String, dynamic> meta) =>
      _secure.setSessionMetadata(meta);

  // Non-sensitive display profile cached for offline rendering
  Map<String, dynamic>? get userData {
    final data = _box.read(AppConstants.userKey);
    if (data != null && data is Map) return Map<String, dynamic>.from(data);
    return null;
  }

  set userData(Map<String, dynamic>? value) {
    if (value != null) {
      _box.write(AppConstants.userKey, value);
    } else {
      _box.remove(AppConstants.userKey);
    }
  }

  // FCM Token
  String? get fcmToken => _box.read(AppConstants.fcmTokenKey);
  set fcmToken(String? value) => _box.write(AppConstants.fcmTokenKey, value);

  // Generic helpers
  bool? getBool(String key) => _box.read<bool>(key);
  void setBool(String key, bool value) => _box.write(key, value);

  // Last pending Razorpay order ID (non-secret reference for interrupted payment recovery).
  static const String _pendingRzpOrderKey = 'pending_razorpay_order_id';

  String? get pendingRazorpayOrderId => _box.read<String>(_pendingRzpOrderKey);
  set pendingRazorpayOrderId(String? value) {
    if (value != null && value.trim().isNotEmpty) {
      _box.write(_pendingRzpOrderKey, value.trim());
    } else {
      _box.remove(_pendingRzpOrderKey);
    }
  }

  // Recently viewed products (ids only; products are always re-fetched from
  // the API so nothing stale is rendered).
  static const String _recentlyViewedKey = 'recently_viewed_products';

  List<String> get recentlyViewedIds {
    final raw = _box.read<dynamic>(_recentlyViewedKey);
    if (raw is List) {
      return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }
    return <String>[];
  }

  void addRecentlyViewedId(String productId, {int max = 12}) {
    if (productId.isEmpty) return;
    final ids = recentlyViewedIds..remove(productId);
    ids.insert(0, productId);
    _box.write(_recentlyViewedKey, ids.take(max).toList());
  }

  void clearRecentlyViewed() => _box.remove(_recentlyViewedKey);

  // Compare list (ids only; max 4 products, products are re-fetched from API).
  static const String _compareKey = 'compare_products';
  static const int compareLimit = 4;

  List<String> get compareIds {
    final raw = _box.read<dynamic>(_compareKey);
    if (raw is List) {
      return raw
          .map((e) => e.toString())
          .where((e) => e.isNotEmpty)
          .take(compareLimit)
          .toList();
    }
    return <String>[];
  }

  void setCompareIds(List<String> ids) {
    _box.write(_compareKey, ids.take(compareLimit).toList());
  }

  void clearCompare() => _box.remove(_compareKey);

  // Recent search queries
  static const String _recentSearchesKey = 'recent_searches';

  List<String> get recentSearches {
    final raw = _box.read<dynamic>(_recentSearchesKey);
    if (raw is List) {
      return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).toList();
    }
    return <String>[];
  }

  void addRecentSearch(String query, {int max = 8}) {
    final value = query.trim();
    if (value.isEmpty) return;
    final items = recentSearches
      ..removeWhere((e) => e.toLowerCase() == value.toLowerCase());
    items.insert(0, value);
    _box.write(_recentSearchesKey, items.take(max).toList());
  }

  void clearRecentSearches() => _box.remove(_recentSearchesKey);

  // Clear sensitive session state without losing user theme preferences
  Future<void> clearSession() async {
    await _secure.clearSession();
    _box.remove(AppConstants.userKey);
  }

  // Clear all storage
  Future<void> clearAll() async {
    await _secure.clearSession();
    await _box.erase();
  }
}
