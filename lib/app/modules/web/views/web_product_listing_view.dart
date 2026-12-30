import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../products/product_listing_controller.dart';
import '../widgets/web_product_card.dart';
import '../widgets/web_shell.dart';
import '../widgets/web_theme.dart';

const Map<String, String> _sortOptions = <String, String>{
  'relevance': 'Relevance',
  'price': 'Price: low to high',
  '-price': 'Price: high to low',
  '-createdAt': 'Newest first',
  '-rating': 'Top rated',
};

/// Website product listing with URL parameters, sidebar filters, sorting and
/// grid layout. Uses the existing ProductListingController.
class WebProductListingView extends StatefulWidget {
  const WebProductListingView({super.key});

  @override
  State<WebProductListingView> createState() => _WebProductListingViewState();
}

class _WebProductListingViewState extends State<WebProductListingView> {
  late final ProductListingController controller;
  bool _synced = false;

  @override
  void initState() {
    super.initState();
    controller = Get.find<ProductListingController>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncUrlParams();
  }

  /// Browser refresh or a new link on the same page can change the query
  /// string without creating a new controller. Keep the controller in sync.
  void _syncUrlParams() {
    if (!_synced) {
      _synced = true;
      return;
    }
    final params = Get.parameters;
    String? param(String key) {
      final value = params[key]?.trim();
      return (value == null || value.isEmpty) ? null : value;
    }

    final category = param('categoryId');
    final subcategory = param('subcategoryId');
    final brand = param('brandId');
    final seller = param('sellerId');
    final search = param('search');
    final title = param('title');
    final sort = param('sort');

    final changed = category != controller.categoryId ||
        subcategory != controller.subcategoryId ||
        brand != controller.brandId ||
        seller != controller.sellerId ||
        search != controller.searchQuery ||
        (title != null && title != controller.title) ||
        (sort != null && sort != controller.sortBy.value);

    if (changed) {
      controller.categoryId = category;
      controller.subcategoryId = subcategory;
      controller.brandId = brand;
      controller.sellerId = seller;
      controller.searchQuery = search;
      if (title != null) controller.title = title;
      if (sort != null) controller.sortBy.value = sort;
      controller.loadFilterAttributes();
      controller.loadProducts(refresh: true);
    }
  }

  Future<void> _openFiltersSheet() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420, maxHeight: 640),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: _WebFiltersPanel(
              controller: controller,
              onApplied: () => Navigator.of(dialogContext).pop(),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final showSidebar = width >= 1024;

    return WebShell(
      child: WebContainer(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: Obx(
                    () => Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          controller.title,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: WebColors.text,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          controller.isLoading.value
                              ? 'Loading products...'
                              : '${controller.totalCount.value} products found',
                          style: const TextStyle(
                            fontSize: 13.5,
                            color: WebColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (!showSidebar)
                  OutlinedButton.icon(
                    onPressed: _openFiltersSheet,
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: const Text('Filters'),
                  ),
                const SizedBox(width: 10),
                Obx(
                  () => Container(
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: WebColors.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: WebColors.line),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: _sortOptions.containsKey(controller.sortBy.value)
                            ? controller.sortBy.value
                            : 'relevance',
                        isDense: true,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: WebColors.text,
                        ),
                        items: _sortOptions.entries
                            .map(
                              (e) => DropdownMenuItem<String>(
                                value: e.key,
                                child: Text(e.value),
                              ),
                            )
                            .toList(),
                        onChanged: (value) {
                          if (value != null) controller.changeSort(value);
                        },
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (showSidebar) ...[
                  SizedBox(
                    width: 270,
                    child: WebPanel(
                      padding: const EdgeInsets.all(18),
                      child: _WebFiltersPanel(controller: controller),
                    ),
                  ),
                  const SizedBox(width: 20),
                ],
                Expanded(child: _buildProducts(width - (showSidebar ? 290 : 40))),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProducts(double availableWidth) {
    final columns = availableWidth >= 1150
        ? 4
        : availableWidth >= 820
            ? 3
            : 2;

    return Obx(() {
      if (controller.isLoading.value && controller.products.isEmpty) {
        return WebProductGridSkeleton(count: columns * 2, columns: columns);
      }
      if (controller.products.isEmpty) {
        if ((controller.errorMessage.value).isNotEmpty) {
          return WebErrorState(
            message: controller.errorMessage.value,
            onRetry: () => controller.loadProducts(refresh: true),
          );
        }
        return WebEmptyState(
          icon: Icons.search_off_rounded,
          title: 'No products found',
          subtitle:
              'Try a different search, remove filters or browse another category.',
          actionLabel: controller.hasActiveFilters ? 'Clear filters' : null,
          onAction: controller.hasActiveFilters ? controller.resetFilters : null,
        );
      }

      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: controller.products.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              mainAxisSpacing: 18,
              crossAxisSpacing: 18,
              childAspectRatio: 0.72,
            ),
            itemBuilder: (context, index) =>
                WebProductCard(product: controller.products[index]),
          ),
          const SizedBox(height: 22),
          if (controller.hasMore.value)
            Center(
              child: OutlinedButton(
                onPressed: controller.isLoadingMore.value
                    ? null
                    : controller.loadMore,
                style: OutlinedButton.styleFrom(
                  foregroundColor: WebColors.indigo,
                  side: const BorderSide(color: WebColors.indigo),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 14,
                  ),
                ),
                child: Text(
                  controller.isLoadingMore.value
                      ? 'Loading...'
                      : 'Load more products',
                ),
              ),
            ),
        ],
      );
    });
  }
}

class _WebFiltersPanel extends StatefulWidget {
  const _WebFiltersPanel({required this.controller, this.onApplied});

  final ProductListingController controller;
  final VoidCallback? onApplied;

  @override
  State<_WebFiltersPanel> createState() => _WebFiltersPanelState();
}

class _WebFiltersPanelState extends State<_WebFiltersPanel> {
  double _minValue = 0;
  double _maxValue = 20000;
  double _rating = 0;
  bool _inStock = false;
  final Map<String, List<String>> _selectedOptions = {};
  final Map<String, Map<String, TextEditingController>> _rangeControllers = {};

  ProductListingController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    _minValue = controller.minPrice.value / 100;
    _maxValue = controller.maxPrice.value > 0
        ? controller.maxPrice.value / 100
        : 20000;
    _rating = controller.minRating.value;
    _inStock = controller.inStockOnly.value;
    controller.optionFilters.forEach((key, values) {
      _selectedOptions[key] = List<String>.from(values);
    });
    for (final attr in controller.filterAttributes) {
      final key = (attr['key'] ?? '').toString();
      final type = (attr['type'] ?? 'text').toString();
      if (type != 'number' && type != 'date') continue;
      final existing = controller.rangeFilters[key] ?? const <String, String>{};
      _rangeControllers[key] = {
        'min': TextEditingController(text: existing['min'] ?? ''),
        'max': TextEditingController(text: existing['max'] ?? ''),
      };
    }
  }

  @override
  void dispose() {
    for (final pair in _rangeControllers.values) {
      pair['min']?.dispose();
      pair['max']?.dispose();
    }
    super.dispose();
  }

  void _apply() {
    final options = <String, List<String>>{};
    _selectedOptions.forEach((key, values) {
      if (values.isNotEmpty) options[key] = List<String>.from(values);
    });
    final ranges = <String, Map<String, String>>{};
    _rangeControllers.forEach((key, ctrls) {
      final min = ctrls['min']?.text.trim() ?? '';
      final max = ctrls['max']?.text.trim() ?? '';
      if (min.isNotEmpty || max.isNotEmpty) {
        ranges[key] = {'min': min, 'max': max};
      }
    });
    controller.applyFilters(
      minPricePaise: _minValue > 0 ? (_minValue * 100).round() : null,
      maxPricePaise: _maxValue < 20000 ? (_maxValue * 100).round() : null,
      rating: _rating > 0 ? _rating : null,
      inStock: _inStock ? true : null,
      options: options,
      ranges: ranges,
    );
    widget.onApplied?.call();
  }

  void _reset() {
    setState(() {
      _minValue = 0;
      _maxValue = 20000;
      _rating = 0;
      _inStock = false;
      _selectedOptions.clear();
      for (final pair in _rangeControllers.values) {
        pair['min']?.clear();
        pair['max']?.clear();
      }
    });
    controller.resetFilters();
    widget.onApplied?.call();
  }

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final attrs = controller.filterAttributes;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Filters',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: WebColors.text,
                  ),
                ),
              ),
              if (controller.hasActiveFilters)
                TextButton(
                  onPressed: _reset,
                  style: TextButton.styleFrom(
                    foregroundColor: WebColors.danger,
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(0, 32),
                  ),
                  child: const Text('Clear all'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Price: ₹${_minValue.round()} - ₹${_maxValue.round()}',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: WebColors.text,
            ),
          ),
          RangeSlider(
            values: RangeValues(
              _minValue.clamp(0, 20000).toDouble(),
              _maxValue.clamp(0, 20000).toDouble(),
            ),
            min: 0,
            max: 20000,
            divisions: 200,
            activeColor: WebColors.indigo,
            labels: RangeLabels(
              '₹${_minValue.round()}',
              '₹${_maxValue.round()}',
            ),
            onChanged: (values) => setState(() {
              _minValue = values.start;
              _maxValue = values.end;
            }),
          ),
          const SizedBox(height: 6),
          const Text(
            'Customer rating',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: WebColors.text,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [0.0, 3.0, 4.0, 4.5].map((value) {
              final selected = _rating == value;
              return ChoiceChip(
                label: Text(value == 0 ? 'Any' : '$value★ & up'),
                selected: selected,
                selectedColor: WebColors.amberSoft,
                labelStyle: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: selected ? WebColors.navy : WebColors.muted,
                ),
                onSelected: (_) => setState(() => _rating = value),
              );
            }).toList(),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            activeThumbColor: WebColors.indigo,
            value: _inStock,
            onChanged: (value) => setState(() => _inStock = value),
            title: const Text(
              'In stock only',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: WebColors.text,
              ),
            ),
          ),
          if (attrs.isNotEmpty) ...[
            const Divider(height: 22),
            for (final attr in attrs) _buildAttributeSection(attr),
          ],
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 42,
            child: FilledButton(
              onPressed: _apply,
              style: FilledButton.styleFrom(
                backgroundColor: WebColors.indigo,
                foregroundColor: Colors.white,
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
              child: const Text('Apply filters'),
            ),
          ),
        ],
      );
    });
  }

  Widget _buildAttributeSection(Map<String, dynamic> attr) {
    final key = (attr['key'] ?? '').toString();
    final label = (attr['label'] ?? key).toString();
    final type = (attr['type'] ?? 'text').toString();

    if (type == 'number' || type == 'date') {
      final ctrls = _rangeControllers[key];
      if (ctrls == null) return const SizedBox.shrink();
      final hintMin = type == 'number' ? '${attr['facetMin'] ?? ''}' : 'YYYY-MM-DD';
      final hintMax = type == 'number' ? '${attr['facetMax'] ?? ''}' : 'YYYY-MM-DD';
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: WebColors.text,
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: ctrls['min'],
                    keyboardType: type == 'number'
                        ? const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          )
                        : TextInputType.datetime,
                    decoration: InputDecoration(
                      labelText: 'Min',
                      hintText: hintMin.isEmpty ? null : hintMin,
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: ctrls['max'],
                    keyboardType: type == 'number'
                        ? const TextInputType.numberWithOptions(
                            decimal: true,
                            signed: true,
                          )
                        : TextInputType.datetime,
                    decoration: InputDecoration(
                      labelText: 'Max',
                      hintText: hintMax.isEmpty ? null : hintMax,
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

    final selected = _selectedOptions[key] ?? <String>[];
    final isSingle = type == 'dropdown' || type == 'radio';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: WebColors.text,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: options.map((option) {
              final value = (option['value'] ?? '').toString();
              final optLabel = (option['label'] ?? value).toString();
              final count = option['count'];
              final isSelected = selected.contains(value);
              return FilterChip(
                label: Text(count is num ? '$optLabel ($count)' : optLabel),
                selected: isSelected,
                selectedColor: WebColors.amberSoft,
                labelStyle: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: isSelected ? WebColors.navy : WebColors.muted,
                ),
                onSelected: (_) {
                  setState(() {
                    if (isSingle) {
                      if (isSelected) {
                        _selectedOptions.remove(key);
                      } else {
                        _selectedOptions[key] = [value];
                      }
                    } else {
                      final list =
                          _selectedOptions.putIfAbsent(key, () => <String>[]);
                      if (list.contains(value)) {
                        list.remove(value);
                      } else {
                        list.add(value);
                      }
                      if (list.isEmpty) _selectedOptions.remove(key);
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
