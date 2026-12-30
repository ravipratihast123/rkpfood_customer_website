import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/utils/image_url.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shimmer_loading.dart';
import 'categories_controller.dart';

class CategoriesView extends GetView<CategoriesController> {
  const CategoriesView({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(title: const Text('Categories')),
      body: Obx(() {
        if (controller.isLoading.value) return const ShimmerListLoading();

        if (controller.categories.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.category_outlined,
            title: 'No categories yet',
            subtitle: 'Categories appear here as soon as the store adds them.',
            buttonText: 'Retry',
            onPressed: controller.loadCategories,
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 110,
              child: Container(
                decoration: BoxDecoration(
                  color: palette.surface,
                  border: Border(right: BorderSide(color: palette.border)),
                ),
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  itemCount: controller.categories.length,
                  itemBuilder: (context, index) {
                    final category = controller.categories[index];
                    return Obx(() {
                      final selected =
                          controller.selectedCategory.value?.id == category.id;
                      return InkWell(
                        onTap: () => controller.selectCategory(category),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          margin: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          padding: const EdgeInsets.symmetric(
                              vertical: 12, horizontal: 6),
                          decoration: BoxDecoration(
                            color: selected
                                ? palette.primarySoft
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: 48,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? palette.surface
                                      : palette.surfaceAlt,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: selected
                                        ? AppColors.primary
                                            .withValues(alpha: 0.25)
                                        : Colors.transparent,
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: (category.image?.url?.isNotEmpty ??
                                        false)
                                    ? CachedNetworkImage(
                                        imageUrl: displayImageUrl(category.image!.url),
                                        fit: BoxFit.cover,
                                        memCacheWidth: 140,
                                        errorWidget: (_, __, ___) => const Icon(
                                            Icons.category_rounded,
                                            size: 20,
                                            color: AppColors.primary),
                                      )
                                    : const Icon(Icons.category_rounded,
                                        size: 20, color: AppColors.primary),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                category.name ?? '',
                                textAlign: TextAlign.center,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  height: 1.2,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: selected
                                      ? AppColors.primary
                                      : palette.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    });
                  },
                ),
              ),
            ),
            Expanded(
              child: Obx(() {
                final selected = controller.selectedCategory.value;

                return CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                selected?.name ?? 'Browse',
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            TextButton(
                              onPressed: selected == null
                                  ? null
                                  : () => Get.toNamed(
                                        AppRoutes.productListing,
                                        arguments: {
                                          'categoryId': selected.id,
                                          'title': selected.name,
                                        },
                                      ),
                              child: const Text('View all'),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (controller.subcategories.isEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: palette.surfaceAlt,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                              children: [
                                Icon(Icons.grid_view_rounded,
                                    size: 30, color: palette.textHint),
                                const SizedBox(height: 10),
                                Text(
                                  'No subcategories',
                                  style:
                                      Theme.of(context).textTheme.titleSmall,
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Show all products in ${selected?.name ?? 'this category'}.',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: palette.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                ElevatedButton(
                                  onPressed: () => Get.toNamed(
                                    AppRoutes.productListing,
                                    arguments: {
                                      'categoryId': selected?.id,
                                      'title': selected?.name,
                                    },
                                  ),
                                  child: const Text('Browse products'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        sliver: SliverGrid(
                          gridDelegate:
                              const SliverGridDelegateWithMaxCrossAxisExtent(
                            maxCrossAxisExtent: 150,
                            childAspectRatio: 0.86,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              final sub = controller.subcategories[index];
                              return InkWell(
                                borderRadius: BorderRadius.circular(18),
                                onTap: () => Get.toNamed(
                                  AppRoutes.productListing,
                                  arguments: {
                                    'subcategoryId': sub.id,
                                    'title': sub.name,
                                  },
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: palette.surface,
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(color: palette.border),
                                  ),
                                  padding: const EdgeInsets.all(12),
                                  child: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Container(
                                        width: 52,
                                        height: 52,
                                        decoration: BoxDecoration(
                                          color: palette.surfaceAlt,
                                          borderRadius:
                                              BorderRadius.circular(16),
                                        ),
                                        clipBehavior: Clip.antiAlias,
                                        child: (sub.image?.url?.isNotEmpty ??
                                                false)
                                            ? CachedNetworkImage(
                                                imageUrl: displayImageUrl(sub.image!.url),
                                                fit: BoxFit.cover,
                                                memCacheWidth: 160,
                                                errorWidget: (_, __, ___) =>
                                                    const Icon(
                                                        Icons.folder_rounded,
                                                        color:
                                                            AppColors.primary),
                                              )
                                            : const Icon(
                                                Icons.folder_rounded,
                                                color: AppColors.primary),
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        sub.name ?? '',
                                        textAlign: TextAlign.center,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          height: 1.25,
                                          fontWeight: FontWeight.w600,
                                          color: palette.textPrimary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                            childCount: controller.subcategories.length,
                          ),
                        ),
                      ),
                  ],
                );
              }),
            ),
          ],
        );
      }),
    );
  }
}
