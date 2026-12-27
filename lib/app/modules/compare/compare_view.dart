import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/product_model.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_lottie_widgets.dart';
import '../../widgets/shimmer_loading.dart';
import 'compare_controller.dart';

class CompareView extends GetView<CompareController> {
  const CompareView({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Compare products'),
        actions: [
          Obx(() {
            if (controller.selectedIds.isEmpty) return const SizedBox.shrink();
            return TextButton(
              onPressed: controller.clear,
              child: const Text('Clear'),
            );
          }),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.products.isEmpty) {
          return const AppFullScreenLoader(message: 'Loading comparison...');
        }
        if (controller.errorMessage.value.isNotEmpty &&
            controller.products.isEmpty) {
          return AppErrorView(
            message: controller.errorMessage.value,
            onRetry: controller.load,
          );
        }
        if (controller.selectedIds.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: EmptyStateWidget(
                icon: Icons.compare_arrows_rounded,
                title: 'No products to compare',
                subtitle:
                    'Open a product and tap the compare icon to add it here (up to 4).',
                buttonText: 'Browse products',
                onPressed: () => Get.offNamedUntil(AppRoutes.main, (r) => false),
              ),
            ),
          );
        }
        if (controller.products.isEmpty) {
          return const AppFullScreenLoader(message: 'Loading products...');
        }
        return RefreshIndicator(
          onRefresh: controller.load,
          color: AppColors.primary,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Text(
                  '${controller.products.length} of ${CompareController.maxItems} selected',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: palette.textSecondary,
                  ),
                ),
              ),
              _buildTable(context),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildTable(BuildContext context) {
    final palette = context.palette;
    final products = controller.products;
    final attrKeys = <String>{};
    for (final p in products) {
      final attrs = p.attributes;
      if (attrs != null) attrKeys.addAll(attrs.keys);
    }

    final rows = <MapEntry<String, String Function(ProductModel)>>[
      MapEntry('Price', (p) => formatMoney(p.price)),
      MapEntry(
        'MRP',
        (p) => p.compareAtPrice != null ? formatMoney(p.compareAtPrice!) : '—',
      ),
      MapEntry(
        'Discount',
        (p) => p.hasDiscount ? '${p.discountPercentage}%' : '—',
      ),
      MapEntry(
        'Rating',
        (p) => p.reviewCount > 0
            ? '${p.rating.toStringAsFixed(1)} ★ (${p.reviewCount})'
            : '—',
      ),
      MapEntry(
        'Stock',
        (p) => p.isInStock ? '${p.stock} in stock' : 'Out of stock',
      ),
      MapEntry('Brand', (p) => p.brand?.name ?? '—'),
      MapEntry('Category', (p) => p.category?.name ?? '—'),
      MapEntry('Seller', (p) => p.seller?.businessName ?? '—'),
      ...attrKeys.map(
        (k) => MapEntry(
          k.replaceAll('_', ' '),
          (ProductModel p) => p.attributes?[k]?.toString() ?? '—',
        ),
      ),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.all(16),
      child: Table(
        defaultVerticalAlignment: TableCellVerticalAlignment.middle,
        columnWidths: {
          0: const FixedColumnWidth(96),
          for (var i = 0; i < products.length; i++)
            i + 1: const FixedColumnWidth(152),
        },
        border: TableBorder(
          horizontalInside: BorderSide(color: palette.border),
          verticalInside: BorderSide(color: palette.border),
          top: BorderSide(color: palette.border),
          bottom: BorderSide(color: palette.border),
          left: BorderSide(color: palette.border),
          right: BorderSide(color: palette.border),
          borderRadius: BorderRadius.circular(16),
        ),
        children: [
          TableRow(
            decoration: BoxDecoration(color: palette.surfaceAlt),
            children: [
              const _Cell(text: '', bold: true),
              for (final p in products) _ProductHeader(product: p),
            ],
          ),
          for (final row in rows)
            TableRow(
              children: [
                _Cell(text: row.key, bold: true),
                for (final p in products) _Cell(text: row.value(p)),
              ],
            ),
        ],
      ),
    );
  }
}

class _ProductHeader extends StatelessWidget {
  const _ProductHeader({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.all(10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                onTap: () => Get.toNamed(
                  AppRoutes.productDetail,
                  arguments: {'productId': product.id},
                  parameters: product.id == null
                      ? null
                      : {'productId': product.id!},
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: SizedBox(
                    width: 84,
                    height: 84,
                    child: product.mainImage.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: product.mainImage,
                            fit: BoxFit.cover,
                            memCacheWidth: 240,
                            errorWidget: (_, __, ___) => Container(
                              color: palette.surfaceAlt,
                              child: Icon(Icons.image_not_supported_outlined,
                                  color: palette.textHint),
                            ),
                          )
                        : Container(
                            color: palette.surfaceAlt,
                            child: Icon(Icons.image_outlined,
                                color: palette.textHint),
                          ),
                  ),
                ),
              ),
              Positioned(
                top: -6,
                right: -6,
                child: Material(
                  color: palette.surface,
                  shape: const CircleBorder(),
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Get.find<CompareController>().remove(
                      product.id ?? '',
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(3),
                      child: Icon(Icons.close_rounded,
                          size: 15, color: palette.textSecondary),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            product.name ?? '',
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({required this.text, this.bold = false});

  final String text;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      child: Text(
        text,
        style: TextStyle(
          fontSize: bold ? 12 : 12.5,
          fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
          color: bold ? palette.textSecondary : palette.textPrimary,
        ),
      ),
    );
  }
}
