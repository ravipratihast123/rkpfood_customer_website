import 'package:get/get.dart';

import 'main_controller.dart';
import '../categories/categories_controller.dart';
import '../home/home_controller.dart';
import '../profile/profile_controller.dart';

class MainBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => MainController());
    Get.lazyPut(() => HomeController());
    Get.lazyPut(() => CategoriesController());
    Get.lazyPut(() => ProfileController());
    // CartController and WishlistController are permanent app-wide services
    // registered in InitialBinding.
  }
}
