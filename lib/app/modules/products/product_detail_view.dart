import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_rating_bar/flutter_rating_bar.dart';
import 'package:get/get.dart';

import '../../core/constants/app_assets.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/image_url.dart';
import '../../core/utils/product_colors.dart';
import '../../data/models/product_model.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_lottie_widgets.dart';
import '../../widgets/product_card.dart';
import '../../widgets/quantity_stepper.dart';
import '../../widgets/section_header.dart';
import '../../widgets/shimmer_loading.dart';
import '../compare/compare_controller.dart';
import 'product_detail_controller.dart';

/// Premium product detail screen.
class ProductDetailView extends GetView<ProductDetailController> {
  const ProductDetailView({super.key});

  // Brand tokens kept as named constants so the whole screen stays in sync
  // with the premium indigo palette.
  static const Color _link = AppColors.primary;
  static const Color _addToCartYellow = AppColors.primary;
  static const Color _buyNowOrange = AppColors.secondary;
  static const double _maxContentWidth = 1240;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        backgroundColor: palette.background,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Get.back(),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.smart_toy_outlined),
            tooltip: 'Ask AI',
            onPressed: () => Get.toNamed(
              AppRoutes.productChat,
              arguments: {
                'productId': controller.product.value?.id,
                'variantId': controller.selectedVariant.value?.id,
              },
            ),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const ShimmerListLoading();
        }

        final product = controller.product.value;
        controller.selectedVariant.value; // register variant changes
        if (product == null) {
          return AppErrorView(
            title: controller.errorMessage.value ==
                    ProductDetailController.noProductMessage
                ? 'No product selected'
                : 'Product unavailable',
            message: controller.errorMessage.value.isEmpty
                ? 'This product could not be loaded.'
                : controller.errorMessage.value,
            onRetry: controller.retry,
          );
        }

        return LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: _buildTopSection(context, product, wide),
                ),
                SliverToBoxAdapter(
                  child: _buildAbout(context, product),
                ),
                SliverToBoxAdapter(
                  child: _buildSpecifications(context, product),
                ),
                SliverToBoxAdapter(child: _buildPriceHistory(context)),
                SliverToBoxAdapter(
                  child: _buildReviews(context, product),
                ),
                if (controller.relatedProducts.isNotEmpty)
                  SliverToBoxAdapter(child: _buildRelated(context)),
                const SliverToBoxAdapter(child: SizedBox(height: 28)),
              ],
            );
          },
        );
      }),
      bottomNavigationBar: Obx(() {
        final product = controller.product.value;
        controller.selectedVariant.value; // register variant changes
        if (product == null || controller.isLoading.value) {
          return const SizedBox.shrink();
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 900) return const SizedBox.shrink();
            return _buildMobileBottomBar(context, product);
          },
        );
      }),
    );
  }

  // ─── Top section: gallery + buy box ──────────────────────────────────────

  Widget _buildTopSection(
    BuildContext context,
    ProductModel product,
    bool wide,
  ) {
    final gallery = _buildGallery(context, product);
    final buyBox = _buildBuyBox(context, product, wide: wide);
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxContentWidth),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
              wide ? 24 : 12, 16, wide ? 24 : 12, 0),
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 5, child: gallery),
                    const SizedBox(width: 24),
                    Expanded(flex: 5, child: buyBox),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    gallery,
                    const SizedBox(height: 12),
                    buyBox,
                  ],
                ),
        ),
      ),
    );
  }

  List<String> _galleryImages(ProductModel product) {
    final variant = controller.selectedVariant.value;
    final variantImages = (variant?.images ?? const <ImageModel>[])
        .map((image) => displayImageUrl(image.url))
        .where((url) => url.isNotEmpty)
        .toList();
    final productImages = product.images
        .map((image) => displayImageUrl(image.url))
        .where((url) => url.isNotEmpty)
        .toList();
    final merged = <String>[];
    for (final url in [...variantImages, ...productImages]) {
      if (!merged.contains(url)) merged.add(url);
    }
    return merged;
  }

  Widget _buildGallery(BuildContext context, ProductModel product) {
    final palette = context.palette;
    final images = _galleryImages(product);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  height: 360,
                  width: double.infinity,
                  color: Colors.white,
                  child: PageView.builder(
                    controller: controller.galleryPageController,
                    itemCount: images.isEmpty ? 1 : images.length,
                    onPageChanged: (index) {
                      HapticFeedback.selectionClick();
                      controller.selectImage(index);
                    },
                    itemBuilder: (context, index) {
                      if (images.isEmpty) {
                        return Center(
                          child: Icon(Icons.image_outlined,
                              size: 64, color: palette.textHint),
                        );
                      }
                      return InteractiveViewer(
                        minScale: 1,
                        maxScale: 4,
                        child: Hero(
                          tag: 'product-${product.id}',
                          child: CachedNetworkImage(
                            imageUrl: images[index],
                            fit: BoxFit.contain,
                            memCacheWidth: 1200,
                            placeholder: (_, __) =>
                                Container(color: palette.surfaceAlt),
                            errorWidget: (_, __, ___) => Container(
                              color: palette.surfaceAlt,
                              child: Icon(Icons.image_not_supported_outlined,
                                  size: 48, color: palette.textHint),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Column(
                  children: [
                    Obx(() {
                      final compare = Get.find<CompareController>();
                      final selected = compare.isSelected(product.id);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _CircleAction(
                          icon: selected
                              ? Icons.compare_arrows_rounded
                              : Icons.compare_arrows_outlined,
                          onTap: () async {
                            final toggled = await compare.toggle(product.id);
                            if (!toggled) return;
                            Get.snackbar(
                              selected
                                  ? 'Removed from compare'
                                  : 'Added to compare',
                              selected
                                  ? 'Product removed from comparison.'
                                  : 'Open Compare to see products side by side.',
                              snackPosition: SnackPosition.BOTTOM,
                              mainButton: TextButton(
                                onPressed: () =>
                                    Get.toNamed(AppRoutes.compare),
                                child: const Text('Compare'),
                              ),
                            );
                          },
                        ),
                      );
                    }),
                    _CircleAction(
                      icon: Icons.share_rounded,
                      onTap: () {
                        Clipboard.setData(
                          ClipboardData(text: product.name ?? 'Product'),
                        );
                        Get.snackbar(
                            'Copied', 'Product name copied to clipboard');
                      },
                    ),
                  ],
                ),
              ),
              if (product.hasDiscount)
                Positioned(
                  left: 8,
                  bottom: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.discount,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${product.discountPercentage}% off',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              if (images.length > 1)
                Positioned(
                  right: 8,
                  bottom: 8,
                  child: Obx(() {
                    final selected = controller.selectedImageIndex.value;
                    final safe = selected.clamp(0, images.length - 1) + 1;
                    return Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.6),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        '$safe/${images.length}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    );
                  }),
                ),
            ],
          ),
          if (images.length > 1) ...[
            const SizedBox(height: 10),
            SizedBox(
              height: 58,
              child: Obx(() {
                final selected = controller.selectedImageIndex.value;
                return ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                    final active = selected == index;
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        controller.galleryPageController.animateToPage(
                          index,
                          duration: const Duration(milliseconds: 240),
                          curve: Curves.easeOutCubic,
                        );
                        controller.selectImage(index);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        width: 58,
                        height: 58,
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          color: palette.surfaceAlt,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: active
                                ? _link
                                : palette.border,
                            width: active ? 2 : 1.6,
                          ),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: CachedNetworkImage(
                            imageUrl: images[index],
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) => Container(
                              color: palette.surfaceAlt,
                              child: Icon(Icons.image_outlined,
                                  size: 20, color: palette.textHint),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
          ],
        ],
      ),
    );
  }

  // ─── Buy box ─────────────────────────────────────────────────────────────

  Widget _buildBuyBox(
    BuildContext context,
    ProductModel product, {
    required bool wide,
  }) {
    final palette = context.palette;
    final texts = Theme.of(context).textTheme;
    final price = controller.unitPrice;
    final mrp = product.compareAtPrice ?? 0;
    final discountPct = (mrp > price && mrp > 0)
        ? (((mrp - price) / mrp) * 100).round()
        : product.discountPercentage;
    final savings = mrp > price ? mrp - price : 0;
    final freeDelivery = product.price >= 50000;

    return Container(
      padding: EdgeInsets.all(wide ? 22 : 16),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border),
        boxShadow: AppColors.softShadow(Theme.of(context).brightness),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            product.name ?? '',
            style: texts.headlineSmall?.copyWith(
              fontSize: wide ? 23 : 19,
              height: 1.28,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Flexible(
                child: GestureDetector(
                  onTap: () => Get.toNamed(
                    AppRoutes.productListing,
                    arguments: {'title': product.brand?.name},
                  ),
                  child: Text(
                    product.brand?.name != null
                        ? 'Visit the ${product.brand!.name} Store'
                        : 'Verified marketplace product',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: _link,
                    ),
                  ),
                ),
              ),
              if (product.isFeatured) ...[
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: palette.primarySoft,
                    borderRadius: BorderRadius.circular(5),
                  ),
                  child: const Text(
                    'FEATURED',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              if (product.rating > 0) ...[
                RatingBarIndicator(
                  rating: product.rating,
                  itemSize: 16,
                  unratedColor: palette.border,
                  itemBuilder: (_, __) =>
                      const Icon(Icons.star_rounded, color: AppColors.starFilled),
                ),
                const SizedBox(width: 6),
                Text(
                  product.rating.toStringAsFixed(1),
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
              ],
              GestureDetector(
                onTap: () => Get.toNamed(
                  AppRoutes.reviews,
                  arguments: {'productId': product.id},
                ),
                child: Text(
                  '${formatCount(product.reviewCount)} ratings',
                  style: const TextStyle(
                    fontSize: 12.5,
                    color: _link,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: palette.border),
          ),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            transitionBuilder: (child, animation) => FadeTransition(
              opacity: animation,
              child: SizeTransition(
                sizeFactor: animation,
                alignment: Alignment.topCenter,
                child: child,
              ),
            ),
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: Alignment.centerLeft,
              children: [
                ...previousChildren,
                if (currentChild != null) currentChild,
              ],
            ),
            child: Column(
              key: ValueKey('price-$price-$mrp'),
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      formatMoney(price),
                      style: texts.headlineMedium?.copyWith(
                        fontSize: 30,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.6,
                      ),
                    ),
                    if (mrp > price && price > 0) ...[
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Text(
                          formatMoney(mrp),
                          style: TextStyle(
                            fontSize: 13,
                            color: palette.textHint,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: palette.textHint,
                          ),
                        ),
                      ),
                    ],
                    if (discountPct > 0) ...[
                      const SizedBox(width: 8),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Text(
                          '-$discountPct%',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: AppColors.discount,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (savings > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      'You save ${formatMoney(savings)}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.discount,
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.only(top: 3),
                  child: Text(
                    'Inclusive of all taxes',
                    style: TextStyle(fontSize: 11.5, color: palette.textHint),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: palette.border),
          ),
          _buildVariantSelector(context, product),
          if (product.variants.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: Divider(height: 1, color: palette.border),
            ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.isInStock
                          ? (product.stock <= 5
                              ? 'Only ${product.stock} left in stock - order soon.'
                              : 'In Stock')
                          : 'Currently unavailable.',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: product.isInStock
                            ? (product.stock <= 5
                                ? const Color(0xFFB12704)
                                : AppColors.success)
                            : AppColors.error,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Quantity',
                      style: TextStyle(
                          fontSize: 12, color: palette.textSecondary),
                    ),
                  ],
                ),
              ),
              Obx(
                () => QuantityStepper(
                  value: controller.quantity.value,
                  max: controller.maxQuantity == 0 ? 1 : controller.maxQuantity,
                  enabled: controller.maxQuantity > 0,
                  onChanged: (value) {
                    if (value <= controller.maxQuantity) {
                      HapticFeedback.selectionClick();
                      controller.quantity.value = value;
                    }
                  },
                ),
              ),
            ],
          ),
          if (controller.maxQuantity > 0 && controller.maxQuantity <= 5)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Maximum ${controller.maxQuantity} per order',
                style: TextStyle(fontSize: 11.5, color: palette.textSecondary),
              ),
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: palette.surfaceAlt,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(top: 1),
                      child: Icon(Icons.local_shipping_outlined,
                          size: 17, color: palette.textPrimary),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          style: TextStyle(
                            fontSize: 12.5,
                            height: 1.4,
                            color: palette.textSecondary,
                          ),
                          children: [
                            TextSpan(
                              text: freeDelivery
                                  ? 'FREE delivery '
                                  : 'Delivery: ₹49 ',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: palette.textPrimary,
                              ),
                            ),
                            const TextSpan(text: 'in 3-5 days. '),
                            TextSpan(
                              text: freeDelivery
                                  ? ''
                                  : 'FREE delivery above ₹500.',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.success,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (product.seller != null) ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.storefront_outlined,
                          size: 17, color: palette.textPrimary),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            style: TextStyle(
                              fontSize: 12.5,
                              color: palette.textSecondary,
                            ),
                            children: [
                              const TextSpan(text: 'Sold by '),
                              TextSpan(
                                text: product.seller!.businessName ?? 'Seller',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: _link,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const Icon(Icons.verified_rounded,
                          size: 16, color: AppColors.success),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (wide) ...[
            const SizedBox(height: 14),
            if (product.isInStock)
              Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _addToCartYellow,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: controller.isAddingToCart.value
                          ? null
                          : controller.addToCart,
                      icon: controller.isAddingToCart.value
                          ? const AppInlineLoader(
                              assetPath: AppAssets.addToCart,
                              size: 20,
                            )
                          : const Icon(Icons.add_shopping_cart_rounded,
                              size: 18),
                      label: const Text('Add to Cart',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _buyNowOrange,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: controller.buyNow,
                      icon: const Icon(Icons.bolt_rounded, size: 19),
                      label: const Text('Buy Now',
                          style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              )
            else
              _buildNotifyButton(context),
          ],
        ],
      ),
    );
  }

  // ─── Variants ────────────────────────────────────────────────────────────

  Widget _buildVariantSelector(BuildContext context, ProductModel product) {
    if (product.variants.isEmpty) return const SizedBox.shrink();
    final palette = context.palette;
    final colorVariants = product.variants.where(isColorVariant).toList();
    final otherVariants =
        product.variants.where((v) => !isColorVariant(v)).toList();
    final selected = controller.selectedVariant.value;
    final selectedIsColor = selected != null && isColorVariant(selected);

    String rawGroup = '';
    if (otherVariants.isNotEmpty) {
      final attrs = otherVariants.first.attributes;
      if (attrs != null && attrs['group'] != null) {
        rawGroup = attrs['group'].toString();
      }
    }
    final otherGroup = rawGroup.isEmpty ? 'Options' : rawGroup;
    final selectedColorLabel = selectedIsColor
        ? '${selected.name ?? ''}${selected.price > product.price ? '  (+${formatMoney(selected.price - product.price)})' : ''}'
        : 'Select';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (colorVariants.isNotEmpty) ...[
          Row(
            children: [
              const Text('Colour:',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Text(
                    selectedColorLabel,
                    key: ValueKey(
                        'color-${selectedIsColor ? selected.id : 'none'}'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selectedIsColor
                          ? palette.textPrimary
                          : palette.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: colorVariants.map((v) => _colorSwatch(context, v)).toList(),
          ),
        ],
        if (colorVariants.isNotEmpty && otherVariants.isNotEmpty)
          const SizedBox(height: 12),
        if (otherVariants.isNotEmpty) ...[
          Row(
            children: [
              Text('${_titleCase(otherGroup)}:',
                  style: const TextStyle(
                      fontSize: 13.5, fontWeight: FontWeight.w700)),
              const SizedBox(width: 8),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: Text(
                    selected != null && !selectedIsColor
                        ? (selected.name ?? '')
                        : 'Select',
                    key: ValueKey('option-${selected?.id ?? 'none'}'),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: selected != null && !selectedIsColor
                          ? palette.textPrimary
                          : palette.textSecondary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: otherVariants.map((v) => _optionChip(context, v)).toList(),
          ),
        ],
      ],
    );
  }

  Widget _colorSwatch(BuildContext context, VariantModel variant) {
    final palette = context.palette;
    final selected = controller.selectedVariant.value?.id == variant.id;
    final available = variant.stock > 0;
    final color = productColorFromName(variant.name);
    final foreground = readableOn(color);

    return Tooltip(
      message:
          '${variant.name ?? 'Colour'}${available ? '' : ' (out of stock)'}',
      child: Semantics(
        selected: selected,
        button: true,
        label: variant.name ?? 'Colour',
        child: GestureDetector(
          onTap: available
              ? () {
                  HapticFeedback.selectionClick();
                  controller.selectVariant(variant);
                }
              : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: selected ? _link : Colors.transparent,
                width: 2,
              ),
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(color: palette.border, width: 1),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: color.withValues(alpha: 0.38),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: !available
                  ? Icon(Icons.close_rounded, size: 17, color: foreground)
                  : selected
                      ? Icon(Icons.check_rounded, size: 19, color: foreground)
                      : null,
            ),
          ),
        ),
      ),
    );
  }

  Widget _optionChip(BuildContext context, VariantModel variant) {
    final palette = context.palette;
    final selected = controller.selectedVariant.value?.id == variant.id;
    final available = variant.stock > 0;
    final label = variant.name ??
        (variant.attributes != null
            ? variant.attributes!.entries
                .where((e) => e.key != 'group')
                .map((e) => e.value)
                .join(' · ')
            : 'Option');

    return GestureDetector(
      onTap: available
          ? () {
              HapticFeedback.selectionClick();
              controller.selectVariant(variant);
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? palette.primarySoft : palette.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? _link : palette.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label.isEmpty ? 'Option' : label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: available
                    ? (selected ? _link : palette.textPrimary)
                    : palette.textHint,
                decoration: available ? null : TextDecoration.lineThrough,
              ),
            ),
            if (variant.price > 0)
              Padding(
                padding: const EdgeInsets.only(left: 6),
                child: Text(
                  formatMoney(variant.price),
                  style: TextStyle(
                    fontSize: 11,
                    color: palette.textSecondary,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _titleCase(String value) {
    if (value.isEmpty) return value;
    return value
        .split(' ')
        .map((word) => word.isEmpty
            ? word
            : '${word[0].toUpperCase()}${word.substring(1)}')
        .join(' ');
  }

  // ─── About this item ─────────────────────────────────────────────────────

  List<String> _featureBullets(ProductModel product) {
    final description = product.description?.trim() ?? '';
    final bullets = <String>[];
    if (description.isNotEmpty) {
      final parts = description
          .split(RegExp(r'\n+|•'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      if (parts.length > 1) {
        bullets.addAll(parts);
      } else {
        final sentences = description
            .split(RegExp(r'(?<=[.!?])\s+'))
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        if (sentences.length > 1) {
          bullets.addAll(sentences);
        } else {
          bullets.add(description);
        }
      }
    }
    if (product.brand?.name != null) {
      bullets.add('Brand: ${product.brand!.name}');
    }
    if (product.category?.name != null) {
      bullets.add(
          'Category: ${product.category!.name}${product.subcategory?.name != null ? ' › ${product.subcategory!.name}' : ''}');
    }
    bullets.add(product.isInStock
        ? 'Delivery in 3-5 days across India with free delivery above ₹500.'
        : 'Currently out of stock. Set a stock alert to get notified when it is back.');
    bullets.add(
        'Sold by ${product.seller?.businessName ?? 'a verified marketplace seller'} with secure payments and easy returns.');
    return bullets.take(8).toList();
  }

  Widget _buildAbout(BuildContext context, ProductModel product) {
    final bullets = _featureBullets(product);
    if (bullets.isEmpty) return const SizedBox.shrink();
    return _sectionShell(
      context,
      title: 'About this item',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: bullets
            .map((b) => Padding(
                  padding: const EdgeInsets.only(bottom: 7),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 6),
                        child: Icon(Icons.circle,
                            size: 5, color: AppColors.textSecondary),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          b,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: context.palette.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ))
            .toList(),
      ),
    );
  }

  // ─── Product details (specifications) ────────────────────────────────────

  Widget _buildSpecifications(BuildContext context, ProductModel product) {
    final palette = context.palette;
    final attributes = product.attributes ?? const <String, dynamic>{};
    final specs = product.specifications
        .where((s) => s.label.trim().isNotEmpty && s.displayValue.trim().isNotEmpty)
        .toList();

    final rows = <MapEntry<String, String>>[
      if (product.brand?.name != null)
        MapEntry('Brand', product.brand!.name!),
      if (product.category?.name != null)
        MapEntry('Category', product.category!.name!),
      if (product.subcategory?.name != null)
        MapEntry('Subcategory', product.subcategory!.name!),
      if (product.sku != null && product.sku!.isNotEmpty)
        MapEntry('SKU', product.sku!),
      if (product.weight != null && product.weight! > 0)
        MapEntry('Weight', '${product.weight} g'),
      if (specs.isNotEmpty)
        ...specs.map((s) => MapEntry(s.label, s.displayValue))
      else
        ...attributes.entries.map(
          (entry) => MapEntry(
            entry.key.replaceAll('_', ' '),
            entry.value.toString(),
          ),
        ),
    ];

    if (rows.isEmpty) return const SizedBox.shrink();

    return _sectionShell(
      context,
      title: 'Product details',
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Column(
          children: [
            for (var i = 0; i < rows.length; i++)
              Container(
                color: i.isEven ? palette.surfaceAlt : palette.surface,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: 150,
                      child: Text(
                        _titleCase(rows[i].key),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        rows[i].value,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: palette.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  // ─── Price history ───────────────────────────────────────────────────────

  Widget _buildPriceHistory(BuildContext context) {
    final palette = context.palette;
    return Obx(() {
      final result = controller.priceHistory.value;
      if (result == null || result.history.isEmpty) {
        return const SizedBox.shrink();
      }
      final chronological = result.history.reversed.toList();
      final lowest = result.lowestPrice ?? result.currentPrice;
      final highest = result.highestPrice ?? result.currentPrice;
      final isAtLowest = result.currentPrice <= lowest;

      return _sectionShell(
        context,
        title: 'Price history',
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: isAtLowest
                ? AppColors.success.withValues(alpha: 0.12)
                : palette.primarySoft,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            isAtLowest ? 'Lowest price' : 'Tracking price',
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: isAtLowest ? AppColors.success : AppColors.primary,
            ),
          ),
        ),
        child: Column(
          children: [
            SizedBox(
              height: 72,
              width: double.infinity,
              child: CustomPaint(
                painter: _PriceSparklinePainter(
                  prices: chronological.map((p) => p.price).toList(),
                  color: _link,
                  baselineColor: palette.border,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                _PriceStat(
                    label: 'Current',
                    value: formatMoney(result.currentPrice)),
                const SizedBox(width: 18),
                _PriceStat(label: 'Lowest', value: formatMoney(lowest)),
                const SizedBox(width: 18),
                _PriceStat(label: 'Highest', value: formatMoney(highest)),
              ],
            ),
          ],
        ),
      );
    });
  }

  // ─── Reviews ─────────────────────────────────────────────────────────────

  Widget _buildReviews(BuildContext context, ProductModel product) {
    final palette = context.palette;

    return _sectionShell(
      context,
      title: 'Customer reviews',
      trailing: TextButton(
        onPressed: () => Get.toNamed(
          AppRoutes.reviews,
          arguments: {'productId': product.id},
        ),
        child: const Text('See all reviews',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (product.rating > 0) ...[
            Row(
              children: [
                RatingBarIndicator(
                  rating: product.rating,
                  itemSize: 18,
                  unratedColor: palette.border,
                  itemBuilder: (_, __) =>
                      const Icon(Icons.star_rounded, color: AppColors.starFilled),
                ),
                const SizedBox(width: 8),
                Text(
                  '${product.rating.toStringAsFixed(1)} out of 5',
                  style: const TextStyle(
                      fontSize: 13, fontWeight: FontWeight.w700),
                ),
                const SizedBox(width: 8),
                Text(
                  '${formatCount(product.reviewCount)} global ratings',
                  style: TextStyle(
                      fontSize: 12.5, color: palette.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: palette.border),
            const SizedBox(height: 12),
          ],
          Obx(() {
            if (controller.reviews.isEmpty) {
              return Text(
                'No reviews yet. Be the first to review this product.',
                style: TextStyle(fontSize: 12.5, color: palette.textSecondary),
              );
            }
            return Column(
              children: controller.reviews.take(3).map((review) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 13,
                            backgroundColor: palette.primarySoft,
                            child: Text(
                              (review.userName ?? 'U')
                                  .substring(0, 1)
                                  .toUpperCase(),
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            review.userName ?? 'Customer',
                            style: const TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(width: 8),
                          RatingBarIndicator(
                            rating: review.rating,
                            itemSize: 13,
                            unratedColor: palette.border,
                            itemBuilder: (_, __) => const Icon(
                                Icons.star_rounded,
                                color: AppColors.starFilled),
                          ),
                        ],
                      ),
                      if (review.comment != null &&
                          review.comment!.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          review.comment!,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.5,
                            color: palette.textSecondary,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }).toList(),
            );
          }),
        ],
      ),
    );
  }

  // ─── Related products ────────────────────────────────────────────────────

  Widget _buildRelated(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Customers also viewed'),
        SizedBox(
          height: 270,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: controller.relatedProducts.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) => SizedBox(
              width: 168,
              child: ProductCard(
                product: controller.relatedProducts[index],
                heroEnabled: false,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ─── Section layout ──────────────────────────────────────────────────────

  Widget _sectionShell(
    BuildContext context, {
    required String title,
    required Widget child,
    Widget? trailing,
  }) {
    final palette = context.palette;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: _maxContentWidth),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (trailing != null) trailing,
                ],
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.border),
                ),
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Mobile bottom bar ───────────────────────────────────────────────────

  Widget _buildNotifyButton(BuildContext context) {
    return Obx(() {
      final subscribed = controller.stockAlertSubscribed.value;
      final busy = controller.isTogglingStockAlert.value;
      return SizedBox(
        width: double.infinity,
        height: 46,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: _addToCartYellow,
            foregroundColor: Colors.white,
            elevation: 0,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          onPressed: busy ? null : controller.toggleStockAlert,
          icon: busy
              ? const AppInlineLoader(size: 16)
              : Icon(
                  subscribed
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  size: 18,
                ),
          label: Text(subscribed ? 'Alert set' : 'Notify me',
              style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      );
    });
  }

  Widget _buildMobileBottomBar(BuildContext context, ProductModel product) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.border)),
        boxShadow: AppColors.softShadow(Theme.of(context).brightness),
      ),
      padding: EdgeInsets.fromLTRB(
        12,
        10,
        12,
        10 + MediaQuery.of(context).padding.bottom,
      ),
      child: Row(
        children: [
          Obx(() {
            final active = controller.isWishlisted;
            return _CircleAction(
              icon: active
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: active ? AppColors.discount : palette.textSecondary,
              onTap: controller.toggleWishlist,
            );
          }),
          const SizedBox(width: 10),
          Expanded(
            child: product.isInStock
                ? SizedBox(
                    height: 46,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _addToCartYellow,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: controller.isAddingToCart.value
                          ? null
                          : controller.addToCart,
                      icon: controller.isAddingToCart.value
                          ? const AppInlineLoader(
                              assetPath: AppAssets.addToCart,
                              size: 20,
                            )
                          : const Icon(Icons.add_shopping_cart_rounded,
                              size: 17),
                      label: const Text('Add to Cart',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w700)),
                    ),
                  )
                : _buildNotifyButton(context),
          ),
          const SizedBox(width: 8),
          if (product.isInStock)
            Expanded(
              child: SizedBox(
                height: 46,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _buyNowOrange,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: controller.buyNow,
                  icon: const Icon(Icons.bolt_rounded, size: 18),
                  label: const Text('Buy Now',
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CircleAction extends StatelessWidget {
  const _CircleAction({
    required this.icon,
    required this.onTap,
    this.color,
  });

  final IconData icon;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(13),
        side: BorderSide(color: palette.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, size: 19, color: color ?? palette.textPrimary),
        ),
      ),
    );
  }
}

class _PriceStat extends StatelessWidget {
  const _PriceStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: 10.5, color: palette.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: palette.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _PriceSparklinePainter extends CustomPainter {
  _PriceSparklinePainter({
    required this.prices,
    required this.color,
    required this.baselineColor,
  });

  final List<int> prices;
  final Color color;
  final Color baselineColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (prices.isEmpty) return;

    final baseline = Paint()
      ..color = baselineColor
      ..strokeWidth = 1;
    canvas.drawLine(
      Offset(0, size.height - 1),
      Offset(size.width, size.height - 1),
      baseline,
    );

    final minPrice = prices.reduce((a, b) => a < b ? a : b).toDouble();
    final maxPrice = prices.reduce((a, b) => a > b ? a : b).toDouble();
    final range = (maxPrice - minPrice) == 0 ? 1.0 : (maxPrice - minPrice);
    const pad = 8.0;
    final usableHeight = size.height - pad * 2;

    double xFor(int i) => prices.length == 1
        ? size.width / 2
        : (size.width * i) / (prices.length - 1);
    double yFor(int price) =>
        pad + usableHeight * (1 - (price - minPrice) / range);

    final path = Path();
    for (var i = 0; i < prices.length; i++) {
      final point = Offset(xFor(i), yFor(prices[i]));
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }

    final fillPath = Path.from(path)
      ..lineTo(xFor(prices.length - 1), size.height)
      ..lineTo(xFor(0), size.height)
      ..close();

    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.22), color.withValues(alpha: 0.0)],
        ).createShader(Offset.zero & size),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    for (var i = 0; i < prices.length; i++) {
      canvas.drawCircle(
        Offset(xFor(i), yFor(prices[i])),
        i == prices.length - 1 ? 4.0 : 2.6,
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PriceSparklinePainter oldDelegate) {
    return oldDelegate.prices != prices || oldDelegate.color != color;
  }
}
