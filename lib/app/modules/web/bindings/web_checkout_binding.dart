import 'package:get/get.dart';

import '../../address/address_controller.dart';
import '../../checkout/checkout_binding.dart';

/// Website checkout needs the existing AddressController for the add address
/// dialog, plus the existing CheckoutController.
class WebCheckoutBinding extends CheckoutBinding {
  @override
  void dependencies() {
    super.dependencies();
    Get.lazyPut<AddressController>(() => AddressController());
  }
}
