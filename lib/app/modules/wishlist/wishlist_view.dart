import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../routes/app_routes.dart';
import '../../widgets/product_card.dart';
import '../../widgets/shimmer_loading.dart';
import 'wishlist_controller.dart';

class WishlistView extends GetView<WishlistController> {
  const WishlistView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Obx(
          () => Text(
            controller.wishlistItems.isEmpty
                ? 'Wishlist'
                : 'Wishlist (${controller.wishlistItems.length})',
          ),
        ),
      ),
      body: Obx(() {
        if (controller.isLoading.value) return const ShimmerGridLoading();

        if (controller.errorMessage.value.isNotEmpty &&
            controller.wishlistItems.isEmpty) {
          return AppErrorView(
            message: controller.errorMessage.value,
            onRetry: controller.loadWishlist,
          );
        }

        if (controller.wishlistItems.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.favorite_border_rounded,
            title: 'Nothing saved yet',
            subtitle:
                'Tap the heart on any product to keep it here for later.',
            buttonText: 'Explore products',
            onPressed: () => Get.offAllNamed(AppRoutes.main),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.loadWishlist,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 1200
                  ? 5
                  : constraints.maxWidth > 900
                      ? 4
                      : constraints.maxWidth > 600
                          ? 3
                          : 2;

              return GridView.builder(
                padding: const EdgeInsets.all(16),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  childAspectRatio: 0.62,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: controller.wishlistItems.length,
                itemBuilder: (context, index) => ProductCard(
                  product: controller.wishlistItems[index],
                  heroEnabled: false,
                ),
              );
            },
          ),
        );
      }),
    );
  }
}
