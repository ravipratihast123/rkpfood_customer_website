import 'package:get/get.dart';
import 'product_chat_controller.dart';

class ProductChatBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => ProductChatController());
  }
}
