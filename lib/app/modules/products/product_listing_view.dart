import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../theme/app_colors.dart';
import '../../widgets/app_lottie_widgets.dart';
import '../../widgets/product_card.dart';
import '../../widgets/shimmer_loading.dart';
import 'product_listing_controller.dart';

class ProductListingView extends GetView<ProductListingController> {
  const ProductListingView({super.key});

  static const _sortOptions = <String, String>{
    'relevance': 'Relevant',
    'price': 'Price: low to high',
    '-price': 'Price: high to low',
    '-createdAt': 'Newest',
    '-rating': 'Top rated',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          (Get.arguments is Map ? (Get.arguments as Map)['title'] : null) ??
              'Products',
        ),
        actions: [
          Obx(
            () => Stack(
              clipBehavior: Clip.none,
              children: [
                IconButton(
                  icon: const Icon(Icons.tune_rounded),
                  onPressed: () => _showFilters(context),
                ),
                if (controller.hasActiveFilters)
                  Positioned(
                    right: 10,
                    top: 10,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: const BoxDecoration(
                        color: AppColors.secondary,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) return const ShimmerGridLoading();

        if (controller.errorMessage.value.isNotEmpty &&
            controller.products.isEmpty) {
          return AppErrorView(
            message: controller.errorMessage.value,
            onRetry: () => controller.loadProducts(refresh: true),
          );
        }

        if (controller.products.isEmpty) {
          return EmptyStateWidget(
            icon: Icons.inventory_2_outlined,
            title: 'No products found',
            subtitle: controller.hasActiveFilters
                ? 'Try removing some filters to see more products.'
                : 'There are no products here yet. Check back soon.',
            buttonText: controller.hasActiveFilters ? 'Clear filters' : null,
            onPressed:
                controller.hasActiveFilters ? controller.resetFilters : null,
          );
        }

        return RefreshIndicator(
          onRefresh: controller.onRefresh,
          child: NotificationListener<ScrollNotification>(
            onNotification: (notification) {
              if (notification.metrics.extentAfter < 400) {
                controller.loadMore();
              }
              return false;
            },
            child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(child: _buildSortBar(context)),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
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
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        childAspectRatio: 0.62,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                      ),
                      delegate: SliverChildBuilderDelegate(
                        (context, index) {
                          if (index >= controller.products.length) {
                            return const Center(
                              child: Padding(
                                padding: EdgeInsets.all(16),
                                child: AppInlineLoader(size: 24),
                              ),
                            );
                          }
                          return ProductCard(
                            product: controller.products[index],
                            heroEnabled: false,
                          );
                        },
                        childCount: controller.products.length +
                            (controller.isLoadingMore.value ? 1 : 0),
                      ),
                    );
                  },
                ),
              ),
            ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildSortBar(BuildContext context) {
    final palette = context.palette;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
          child: Obx(
            () => Text(
              '${controller.totalCount.value} product${controller.totalCount.value == 1 ? '' : 's'} found',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: palette.textSecondary,
              ),
            ),
          ),
        ),
        SizedBox(
          height: 38,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: _sortOptions.entries.map((entry) {
              return Obx(() {
                final selected = controller.sortBy.value == entry.key;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => controller.changeSort(entry.key),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: selected
                            ? palette.primarySoft
                            : palette.surface,
                        borderRadius: BorderRadius.circular(11),
                        border: Border.all(
                          color: selected ? AppColors.primary : palette.border,
                        ),
                      ),
                      child: Text(
                        entry.value,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected
                              ? AppColors.primary
                              : palette.textSecondary,
                        ),
                      ),
                    ),
                  ),
                );
              });
            }).toList(),
          ),
        ),
        const SizedBox(height: 10),
      ],
    );
  }

  Future<void> _showFilters(BuildContext context) async {
    double minValue = controller.minPrice.value / 100;
    double maxValue = controller.maxPrice.value > 0
        ? controller.maxPrice.value / 100
        : 20000;
    double rating = controller.minRating.value;
    bool inStock = controller.inStockOnly.value;

    final selectedOptions = <String, List<String>>{
      for (final e in controller.optionFilters.entries)
        e.key: List<String>.from(e.value),
    };
    final rangeControllers = <String, Map<String, TextEditingController>>{};
    for (final attr in controller.filterAttributes) {
      final key = (attr['key'] ?? '').toString();
      final type = (attr['type'] ?? 'text').toString();
      if (type != 'number' && type != 'date') continue;
      final existing = controller.rangeFilters[key] ?? const <String, String>{};
      rangeControllers[key] = {
        'min': TextEditingController(text: existing['min'] ?? ''),
        'max': TextEditingController(text: existing['max'] ?? ''),
      };
    }

    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (sheetContext) {
          return StatefulBuilder(
            builder: (sheetContext, setState) {
              final palette = sheetContext.palette;
              final texts = Theme.of(sheetContext).textTheme;
              final filterAttrs = controller.filterAttributes;

              return ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(sheetContext).size.height * 0.84,
                ),
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    0,
                    20,
                    20 + MediaQuery.of(sheetContext).padding.bottom,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Filters', style: texts.titleLarge),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Text('Price range', style: texts.titleSmall),
                          const Spacer(),
                          Text(
                            '₹${minValue.round()} – ₹${maxValue.round()}',
                            style: TextStyle(
                              fontSize: 12,
                              color: palette.textSecondary,
                            ),
                          ),
                        ],
                      ),
                      RangeSlider(
                        values: RangeValues(
                          minValue.clamp(0, 20000),
                          maxValue.clamp(0, 20000),
                        ),
                        max: 20000,
                        divisions: 200,
                        labels: RangeLabels(
                          '₹${minValue.round()}',
                          '₹${maxValue.round()}',
                        ),
                        onChanged: (values) => setState(() {
                          minValue = values.start;
                          maxValue = values.end;
                        }),
                      ),
                      const SizedBox(height: 8),
                      Text('Customer rating', style: texts.titleSmall),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: [0.0, 3.0, 4.0, 4.5].map((value) {
                          final selected = rating == value;
                          return ChoiceChip(
                            label: Text(value == 0 ? 'Any' : '$value★ & up'),
                            selected: selected,
                            onSelected: (_) => setState(() => rating = value),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        value: inStock,
                        onChanged: (value) => setState(() => inStock = value),
                        title: Text('In stock only', style: texts.titleSmall),
                      ),
                      if (filterAttrs.isNotEmpty) ...[
                        const Divider(height: 20),
                        Text('Product filters', style: texts.titleSmall),
                        const SizedBox(height: 4),
                        ...filterAttrs.map(
                          (attr) => _buildAttributeFilterSection(
                            attr: attr,
                            selectedOptions: selectedOptions,
                            rangeControllers: rangeControllers,
                            setState: setState,
                            texts: texts,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.of(sheetContext).pop();
                                controller.resetFilters();
                              },
                              child: const Text('Reset'),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: () {
                                final options = <String, List<String>>{};
                                selectedOptions.forEach((key, values) {
                                  if (values.isNotEmpty) {
                                    options[key] = List<String>.from(values);
                                  }
                                });
                                final ranges = <String, Map<String, String>>{};
                                rangeControllers.forEach((key, ctrls) {
                                  final min = ctrls['min']?.text.trim() ?? '';
                                  final max = ctrls['max']?.text.trim() ?? '';
                                  if (min.isNotEmpty || max.isNotEmpty) {
                                    ranges[key] = {'min': min, 'max': max};
                                  }
                                });
                                Navigator.of(sheetContext).pop();
                                controller.applyFilters(
                                  minPricePaise: minValue > 0
                                      ? (minValue * 100).round()
                                      : null,
                                  maxPricePaise: maxValue < 20000
                                      ? (maxValue * 100).round()
                                      : null,
                                  rating: rating > 0 ? rating : null,
                                  inStock: inStock ? true : null,
                                  options: options,
                                  ranges: ranges,
                                );
                              },
                              child: const Text('Apply'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      );
    } finally {
      for (final pair in rangeControllers.values) {
        pair['min']?.dispose();
        pair['max']?.dispose();
      }
    }
  }

  Widget _buildAttributeFilterSection({
    required Map<String, dynamic> attr,
    required Map<String, List<String>> selectedOptions,
    required Map<String, Map<String, TextEditingController>> rangeControllers,
    required StateSetter setState,
    required TextTheme texts,
  }) {
    final key = (attr['key'] ?? '').toString();
    final label = (attr['label'] ?? key).toString();
    final type = (attr['type'] ?? 'text').toString();

    if (type == 'number' || type == 'date') {
      final ctrls = rangeControllers[key];
      if (ctrls == null) return const SizedBox.shrink();
      final hintMin = type == 'number' ? '${attr['facetMin'] ?? ''}' : 'YYYY-MM-DD';
      final hintMax = type == 'number' ? '${attr['facetMax'] ?? ''}' : 'YYYY-MM-DD';
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: texts.titleSmall),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: ctrls['min'],
                    keyboardType: type == 'number'
                        ? const TextInputType.numberWithOptions(
                            decimal: true, signed: true)
                        : TextInputType.datetime,
                    decoration: InputDecoration(
                      labelText: 'Min',
                      hintText: hintMin.isEmpty ? null : hintMin,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: ctrls['max'],
                    keyboardType: type == 'number'
                        ? const TextInputType.numberWithOptions(
                            decimal: true, signed: true)
                        : TextInputType.datetime,
                    decoration: InputDecoration(
                      labelText: 'Max',
                      hintText: hintMax.isEmpty ? null : hintMax,
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    final rawOptions = attr['options'];
    var options = rawOptions is List
        ? rawOptions
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList()
        : <Map<String, dynamic>>[];
    if (type == 'toggle' && options.isEmpty) {
      options = [
        {'label': 'Yes', 'value': 'true'},
        {'label': 'No', 'value': 'false'},
      ];
    }
    if (options.isEmpty) return const SizedBox.shrink();

    final selected = selectedOptions[key] ?? <String>[];
    final isSingle = type == 'dropdown' || type == 'radio';

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: texts.titleSmall),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: options.map((option) {
              final value = (option['value'] ?? '').toString();
              final optLabel = (option['label'] ?? value).toString();
              final count = option['count'];
              final isSelected = selected.contains(value);
              return FilterChip(
                label: Text(
                  count is num ? '$optLabel ($count)' : optLabel,
                ),
                selected: isSelected,
                onSelected: (_) {
                  setState(() {
                    if (isSingle) {
                      if (isSelected) {
                        selectedOptions.remove(key);
                      } else {
                        selectedOptions[key] = [value];
                      }
                    } else {
                      final list =
                          selectedOptions.putIfAbsent(key, () => <String>[]);
                      if (list.contains(value)) {
                        list.remove(value);
                      } else {
                        list.add(value);
                      }
                      if (list.isEmpty) selectedOptions.remove(key);
                    }
                  });
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
