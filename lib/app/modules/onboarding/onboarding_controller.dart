import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../../core/constants/app_assets.dart';
import '../../routes/app_routes.dart';
import '../../services/storage_service.dart';

class OnboardingPage {
  const OnboardingPage({
    required this.asset,
    required this.title,
    required this.description,
  });

  final String asset;
  final String title;
  final String description;
}

class OnboardingController extends GetxController {
  final StorageService _storage = Get.find<StorageService>();

  final PageController pageController = PageController();
  final RxInt currentPage = 0.obs;

  final List<OnboardingPage> pages = const [
    OnboardingPage(
      asset: AppAssets.onboardingDiscover,
      title: 'Discover everything',
      description: 'Browse thousands of products from trusted sellers in one place.',
    ),
    OnboardingPage(
      asset: AppAssets.onboardingSecurePay,
      title: 'Pay securely',
      description: 'Checkout with UPI, cards, wallets, or cash on delivery.',
    ),
    OnboardingPage(
      asset: AppAssets.onboardingFastDelivery,
      title: 'Fast delivery',
      description: 'Track your order and get it delivered to your door.',
    ),
  ];

  bool get isLastPage => currentPage.value == pages.length - 1;

  void onPageChanged(int index) {
    currentPage.value = index;
  }

  void next() {
    if (isLastPage) {
      finish();
      return;
    }
    pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  void skip() {
    finish();
  }

  void finish() {
    _storage.isOnboardingComplete = true;
    Get.offAllNamed(AppRoutes.login);
  }

  @override
  void onClose() {
    pageController.dispose();
    super.onClose();
  }
}
