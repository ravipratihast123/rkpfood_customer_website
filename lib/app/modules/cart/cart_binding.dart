import 'package:get/get.dart';

import 'cart_controller.dart';

class CartBinding extends Bindings {
  @override
  void dependencies() {
    // CartController is app-wide (registered in InitialBinding); never create a
    // second instance here or the cart badge and the screen would diverge.
    if (!Get.isRegistered<CartController>()) {
      Get.put(CartController(), permanent: true);
    }
  }
}
