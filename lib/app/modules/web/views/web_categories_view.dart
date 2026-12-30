import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../categories/categories_controller.dart';
import '../widgets/web_shell.dart';
import '../widgets/web_theme.dart';

/// Website categories page: department list on the left, subcategories on the
/// right. Data comes from the existing CategoriesController.
class WebCategoriesView extends GetView<CategoriesController> {
  const WebCategoriesView({super.key});

  @override
  Widget build(BuildContext context) {
    return WebShell(
      child: WebContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const WebSectionTitle(
              title: 'All Categories',
              subtitle: 'Browse departments and subcategories',
            ),
            Obx(() {
              if (controller.isLoading.value) {
                return const Row(
                  children: [
                    SizedBox(width: 260, child: WebSkeleton(height: 360)),
                    SizedBox(width: 20),
                    Expanded(child: WebSkeleton(height: 360)),
                  ],
                );
              }
              if (controller.categories.isEmpty) {
                return WebEmptyState(
                  icon: Icons.category_outlined,
                  title: 'No categories yet',
                  subtitle:
                      'Categories appear here as soon as the store adds them.',
                  actionLabel: 'Retry',
                  onAction: controller.loadCategories,
                );
              }
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 280,
                    child: WebPanel(
                      padding: const EdgeInsets.all(10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final category in controller.categories)
                            Obx(() {
                              final selected =
                                  controller.selectedCategory.value?.id ==
                                      category.id;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: InkWell(
                                  onTap: () =>
                                      controller.selectCategory(category),
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? WebColors.amberSoft
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(
                                          Icons.category_outlined,
                                          size: 18,
                                          color: selected
                                              ? WebColors.amber
                                              : WebColors.muted,
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: Text(
                                            category.name ?? 'Category',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: selected
                                                  ? FontWeight.w800
                                                  : FontWeight.w600,
                                              color: WebColors.text,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Obx(() {
                      final selected = controller.selectedCategory.value;
                      if (selected == null) {
                        return const SizedBox.shrink();
                      }
                      final subs = controller.subcategories;
                      return WebPanel(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    selected.name ?? 'Category',
                                    style: const TextStyle(
                                      fontSize: 19,
                                      fontWeight: FontWeight.w800,
                                      color: WebColors.text,
                                    ),
                                  ),
                                ),
                                FilledButton(
                                  onPressed: () =>
                                      WebShell.openCategory(selected),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: WebColors.indigo,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 12,
                                    ),
                                  ),
                                  child: const Text('View all products'),
                                ),
                              ],
                            ),
                            if ((selected.description ?? '')
                                .trim()
                                .isNotEmpty) ...[
                              const SizedBox(height: 8),
                              Text(
                                selected.description!,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: WebColors.muted,
                                  height: 1.5,
                                ),
                              ),
                            ],
                            const SizedBox(height: 18),
                            if (subs.isEmpty)
                              const Padding(
                                padding: EdgeInsets.symmetric(vertical: 12),
                                child: Text(
                                  'No subcategories for this department. Use "View all products" to see items.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: WebColors.muted,
                                  ),
                                ),
                              )
                            else
                              GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: subs.length,
                                gridDelegate:
                                    const SliverGridDelegateWithMaxCrossAxisExtent(
                                  maxCrossAxisExtent: 230,
                                  mainAxisSpacing: 14,
                                  crossAxisSpacing: 14,
                                  childAspectRatio: 1.15,
                                ),
                                itemBuilder: (context, index) {
                                  final sub = subs[index];
                                  final image = sub.image?.url ?? '';
                                  return MouseRegion(
                                    cursor: SystemMouseCursors.click,
                                    child: GestureDetector(
                                      onTap: () => WebShell.openCategory(
                                        selected,
                                        subcategory: sub,
                                      ),
                                      child: Container(
                                        decoration: BoxDecoration(
                                          color: WebColors.page,
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: WebColors.line,
                                          ),
                                        ),
                                        padding: const EdgeInsets.all(10),
                                        child: Column(
                                          children: [
                                            Expanded(
                                              child: ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                                child: image.isNotEmpty
                                                    ? CachedNetworkImage(
                                                        imageUrl: image,
                                                        fit: BoxFit.contain,
                                                        memCacheWidth: 220,
                                                        errorWidget: (_, __,
                                                                ___) =>
                                                            const Icon(
                                                          Icons
                                                              .category_outlined,
                                                          color:
                                                              WebColors.amber,
                                                        ),
                                                      )
                                                    : const Icon(
                                                        Icons
                                                            .category_outlined,
                                                        color: WebColors.amber,
                                                      ),
                                              ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              sub.name ?? 'Subcategory',
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w700,
                                                color: WebColors.text,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      );
                    }),
                  ),
                ],
              );
            }),
          ],
        ),
      ),
    );
  }
}
