import 'package:get/get.dart';

import '../cart/cart_controller.dart';
import '../home/home_controller.dart';
import '../wishlist/wishlist_controller.dart';

class MainController extends GetxController {
  final RxInt currentIndex = 0.obs;

  void changePage(int index) {
    if (currentIndex.value == index) return;
    currentIndex.value = index;
    _refreshTab(index);
  }

  /// Keeps each tab fresh without rebuilding its widgets (IndexedStack keeps
  /// state, only the data is re-fetched).
  void _refreshTab(int index) {
    switch (index) {
      case 0:
        if (Get.isRegistered<HomeController>()) {
          Get.find<HomeController>().refreshSilently();
        }
        break;
      case 2:
        if (Get.isRegistered<WishlistController>()) {
          Get.find<WishlistController>().loadWishlist(silent: true);
        }
        break;
      case 3:
        if (Get.isRegistered<CartController>()) {
          Get.find<CartController>().loadCart(silent: true);
        }
        break;
    }
  }
}
