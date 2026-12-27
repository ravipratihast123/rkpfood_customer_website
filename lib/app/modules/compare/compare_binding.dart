import 'package:get/get.dart';
import 'compare_controller.dart';

class CompareBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<CompareController>()) {
      Get.put(CompareController(), permanent: true);
    }
  }
}
