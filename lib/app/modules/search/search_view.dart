import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/constants/app_assets.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_lottie_widgets.dart';
import '../../widgets/product_card.dart';
import '../../widgets/shimmer_loading.dart';
import 'search_controller.dart';

class SearchView extends GetView<AppSearchController> {
  const SearchView({super.key});

  void _submit(AppSearchController controller, String value) {
    controller.searchController.text = value;
    controller.applySuggestion(value);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Search'),
        toolbarHeight: 56,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: TextField(
              controller: controller.searchController,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onChanged: controller.onQueryChanged,
              onSubmitted: controller.search,
              style: TextStyle(fontSize: 14, color: palette.textPrimary),
              decoration: InputDecoration(
                hintText: 'Search products, brands and more',
                isDense: true,
                filled: true,
                fillColor: palette.surfaceAlt,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                prefixIcon: const Icon(Icons.search_rounded, size: 20),
                suffixIcon: Obx(() {
                  final isListening = controller.isListening.value;
                  final isRecognizing = controller.isRecognizingImage.value;
                  return Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isRecognizing)
                        const Padding(
                          padding: EdgeInsets.only(right: 8),
                          child: AppInlineLoader(
                            assetPath: AppAssets.searchPulse,
                            size: 22,
                          ),
                        )
                      else ...[
                        IconButton(
                          icon: Icon(
                            isListening ? Icons.mic_rounded : Icons.mic_none_rounded,
                            size: 20,
                            color: isListening ? AppColors.primary : null,
                          ),
                          onPressed: controller.startVoiceSearch,
                          tooltip: 'Voice search',
                        ),
                        IconButton(
                          icon: const Icon(Icons.camera_alt_rounded, size: 20),
                          onPressed: () => controller.searchByImage(),
                          tooltip: 'Search by image',
                        ),
                      ],
                      ValueListenableBuilder<TextEditingValue>(
                        valueListenable: controller.searchController,
                        builder: (context, value, _) => value.text.isEmpty
                            ? const SizedBox.shrink()
                            : IconButton(
                                icon: const Icon(Icons.close_rounded, size: 17),
                                onPressed: controller.clearQuery,
                              ),
                      ),
                    ],
                  );
                }),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: AppColors.primary),
                ),
              ),
            ),
          ),
          Expanded(
            child: Obx(() {
              if (controller.isLoading.value) return const ShimmerGridLoading();

              if (controller.errorMessage.value.isNotEmpty) {
                return AppErrorView(
                  message: controller.errorMessage.value,
                  onRetry: controller.retry,
                );
              }

              if (!controller.hasSearched.value) {
                return _buildDiscovery(context);
              }

              if (controller.results.isEmpty) {
                return const EmptyStateWidget(
                  icon: Icons.search_off_rounded,
                  title: 'No matching products',
                  subtitle: 'Try a different keyword or check the spelling.',
                );
              }

              return CustomScrollView(
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                      child: Row(
                        children: [
                          Text(
                            '${controller.results.length} result${controller.results.length == 1 ? '' : 's'}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: palette.textSecondary,
                            ),
                          ),
                          const Spacer(),
                          DropdownButton<String>(
                            value: controller.sortBy.value,
                            underline: const SizedBox.shrink(),
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: palette.textPrimary,
                            ),
                            items: const [
                              DropdownMenuItem(
                                  value: 'relevance', child: Text('Relevance')),
                              DropdownMenuItem(
                                  value: 'price',
                                  child: Text('Price: low to high')),
                              DropdownMenuItem(
                                  value: '-price',
                                  child: Text('Price: high to low')),
                              DropdownMenuItem(
                                  value: '-rating', child: Text('Top rated')),
                            ],
                            onChanged: (value) {
                              if (value != null) controller.changeSort(value);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    sliver: SliverLayoutBuilder(
                      builder: (context, constraints) {
                        final width = constraints.crossAxisExtent;
                        final columns = width > 1200
                            ? 5
                            : width > 900
                                ? 4
                                : width > 600
                                    ? 3
                                    : 2;

                        return SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: columns,
                            childAspectRatio: 0.62,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                          ),
                          delegate: SliverChildBuilderDelegate(
                            (context, index) => ProductCard(
                              product: controller.results[index],
                              heroEnabled: false,
                            ),
                            childCount: controller.results.length,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildDiscovery(BuildContext context) {
    final palette = context.palette;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        if (controller.recentSearches.isNotEmpty) ...[
          Row(
            children: [
              Text(
                'Recent searches',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const Spacer(),
              TextButton(
                onPressed: controller.clearHistory,
                child: const Text('Clear'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: controller.recentSearches.map((query) {
              return ActionChip(
                avatar: Icon(Icons.history_rounded,
                    size: 15, color: palette.textSecondary),
                label: Text(query),
                onPressed: () => _submit(controller, query),
              );
            }).toList(),
          ),
          const SizedBox(height: 24),
        ],
        if (controller.categorySuggestions.isNotEmpty) ...[
          Text(
            'Popular categories',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: controller.categorySuggestions.map((name) {
              return ActionChip(
                avatar: const Icon(Icons.trending_up_rounded,
                    size: 15, color: AppColors.primary),
                label: Text(name),
                onPressed: () => _submit(controller, name),
              );
            }).toList(),
          ),
        ],
        const SizedBox(height: 32),
        Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: palette.surfaceAlt,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              const Icon(Icons.search_rounded,
                  size: 40, color: AppColors.primary),
              const SizedBox(height: 12),
              Text(
                'Find what you love',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                'Search across every approved product in the marketplace.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12.5, color: palette.textSecondary),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
