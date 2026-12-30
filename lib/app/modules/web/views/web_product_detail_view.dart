import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/formatters.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/review_model.dart';
import '../../../routes/app_routes.dart';
import '../../products/product_detail_controller.dart';
import '../widgets/web_product_card.dart';
import '../widgets/web_shell.dart';
import '../widgets/web_theme.dart';

/// Desktop product details page. Uses the existing ProductDetailController.
class WebProductDetailView extends StatefulWidget {
  const WebProductDetailView({super.key});

  @override
  State<WebProductDetailView> createState() => _WebProductDetailViewState();
}

class _WebProductDetailViewState extends State<WebProductDetailView> {
  late final ProductDetailController controller;
  String? _loadedId;

  @override
  void initState() {
    super.initState();
    controller = Get.find<ProductDetailController>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Keep the page in sync when only the URL id changes (for example a
    // related product tap or browser forward / back).
    final args = Get.arguments;
    final argId = args is Map ? args['productId'] ?? args['id'] : null;
    final routeId = argId?.toString().isNotEmpty == true
        ? argId.toString()
        : Get.parameters['id'];
    if (routeId == null || routeId.isEmpty) return;
    if (_loadedId == null) {
      _loadedId = routeId;
      final current = controller.product.value?.id;
      if (current != null && current != routeId) {
        controller.loadProduct(routeId);
      }
      return;
    }
    if (_loadedId != routeId) {
      _loadedId = routeId;
      controller.loadProduct(routeId);
    }
  }

  Future<void> _addToCart() async {
    final added = await controller.addToCart();
    if (added && mounted) {
      // Stay on the page; the cart badge in the header updates.
    }
  }

  Future<void> _buyNow() async {
    final added = await controller.addToCart();
    if (added) Get.toNamed(AppRoutes.checkout);
  }

  @override
  Widget build(BuildContext context) {
    return WebShell(
      child: Obx(() {
        if (controller.isLoading.value) return const _DetailSkeleton();
        final product = controller.product.value;
        if (product == null) {
          return WebContainer(
            child: WebErrorState(
              message: controller.errorMessage.value.isEmpty
                  ? 'Product not found.'
                  : controller.errorMessage.value,
              onRetry: controller.retry,
            ),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WebContainer(
              padding: const EdgeInsets.only(top: 18, bottom: 6),
              child: _Breadcrumbs(product: product),
            ),
            WebContainer(
              padding: const EdgeInsets.only(top: 8, bottom: 20),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final stacked = constraints.maxWidth < 820;
                  final gallery = _Gallery(product: product);
                  final info = _BuyBox(
                    product: product,
                    onAddToCart: _addToCart,
                    onBuyNow: _buyNow,
                  );
                  if (stacked) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        gallery,
                        const SizedBox(height: 20),
                        info,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 6, child: gallery),
                      const SizedBox(width: 24),
                      Expanded(flex: 5, child: info),
                    ],
                  );
                },
              ),
            ),
            WebContainer(
              padding: const EdgeInsets.only(top: 4, bottom: 20),
              child: _DetailsSection(product: product),
            ),
            WebContainer(
              padding: const EdgeInsets.only(top: 4, bottom: 20),
              child: _ReviewsSection(controller: controller),
            ),
            if (controller.relatedProducts.isNotEmpty)
              WebContainer(
                padding: const EdgeInsets.only(top: 4, bottom: 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const WebSectionTitle(
                      title: 'You may also like',
                      subtitle: 'More products from the same category',
                    ),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final columns = constraints.maxWidth >= 1100
                            ? 4
                            : constraints.maxWidth >= 820
                                ? 3
                                : 2;
                        return GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: controller.relatedProducts.length,
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: columns,
                            mainAxisSpacing: 18,
                            crossAxisSpacing: 18,
                            childAspectRatio: 0.72,
                          ),
                          itemBuilder: (context, index) => WebProductCard(
                            product: controller.relatedProducts[index],
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
          ],
        );
      }),
    );
  }
}

class _Breadcrumbs extends StatelessWidget {
  const _Breadcrumbs({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final category = product.category;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      children: [
        InkWell(
          onTap: () => Get.offNamed(AppRoutes.webHome),
          child: const Text(
            'Home',
            style: TextStyle(fontSize: 12.5, color: WebColors.muted),
          ),
        ),
        const Icon(Icons.chevron_right_rounded, size: 16, color: WebColors.muted),
        if (category?.id != null) ...[
          InkWell(
            onTap: () => Get.toNamed(
              '/products?categoryId=${category!.id}'
              '&title=${Uri.encodeQueryComponent(category.name ?? 'Products')}',
            ),
            child: Text(
              category?.name ?? 'Products',
              style: const TextStyle(fontSize: 12.5, color: WebColors.muted),
            ),
          ),
          const Icon(
            Icons.chevron_right_rounded,
            size: 16,
            color: WebColors.muted,
          ),
        ],
        Text(
          product.name ?? 'Product',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: WebColors.text,
          ),
        ),
      ],
    );
  }
}

class _Gallery extends StatelessWidget {
  const _Gallery({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final images = product.images
        .map((e) => e.url ?? '')
        .where((url) => url.isNotEmpty)
        .toList();
    final controller = Get.find<ProductDetailController>();

    return WebPanel(
      padding: const EdgeInsets.all(14),
      child: Obx(() {
        final index = controller.selectedImageIndex.value.clamp(
          0,
          images.isEmpty ? 0 : images.length - 1,
        );
        final current = images.isEmpty ? '' : images[index];
        return Column(
          children: [
            AspectRatio(
              aspectRatio: 1.15,
              child: Container(
                decoration: BoxDecoration(
                  color: WebColors.page,
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: current.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: current,
                        fit: BoxFit.contain,
                        memCacheWidth: 900,
                        placeholder: (_, __) =>
                            const ColoredBox(color: Color(0xFFF1F5F9)),
                        errorWidget: (_, __, ___) => const Center(
                          child: Icon(
                            Icons.image_outlined,
                            size: 54,
                            color: WebColors.muted,
                          ),
                        ),
                      )
                    : const Center(
                        child: Icon(
                          Icons.image_outlined,
                          size: 54,
                          color: WebColors.muted,
                        ),
                      ),
              ),
            ),
            if (images.length > 1) ...[
              const SizedBox(height: 12),
              SizedBox(
                height: 68,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (context, i) {
                    final selected = i == index;
                    return MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: GestureDetector(
                        onTap: () => controller.selectImage(i),
                        child: Container(
                          width: 68,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: selected
                                  ? WebColors.amber
                                  : WebColors.line,
                              width: selected ? 2 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: CachedNetworkImage(
                            imageUrl: images[i],
                            fit: BoxFit.cover,
                            memCacheWidth: 160,
                            errorWidget: (_, __, ___) =>
                                const ColoredBox(color: Color(0xFFF1F5F9)),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        );
      }),
    );
  }
}

class _BuyBox extends StatelessWidget {
  const _BuyBox({
    required this.product,
    required this.onAddToCart,
    required this.onBuyNow,
  });

  final ProductModel product;
  final VoidCallback onAddToCart;
  final VoidCallback onBuyNow;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ProductDetailController>();
    final discount = product.discountPercentage;
    final inStock = product.isInStock;

    return WebPanel(
      padding: const EdgeInsets.all(24),
      child: Obx(() {
        final variant = controller.selectedVariant.value;
        final price = controller.unitPrice;
        final compare = product.compareAtPrice;
        final maxQty = controller.maxQuantity;
        final wishlisted = controller.isWishlisted;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if ((product.brand?.name ?? '').isNotEmpty)
              Text(
                product.brand!.name!,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: WebColors.indigo,
                ),
              ),
            const SizedBox(height: 4),
            Text(
              product.name ?? 'Product',
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w800,
                color: WebColors.text,
                height: 1.25,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                WebTag(
                  label: '${product.rating.toStringAsFixed(1)} ★',
                  color: WebColors.navy,
                  background: WebColors.amberSoft,
                ),
                const SizedBox(width: 8),
                Text(
                  '${product.reviewCount} reviews',
                  style: const TextStyle(fontSize: 12.5, color: WebColors.muted),
                ),
                if ((product.seller?.businessName ?? '').isNotEmpty) ...[
                  const SizedBox(width: 12),
                  const Icon(
                    Icons.storefront_outlined,
                    size: 15,
                    color: WebColors.muted,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Sold by ${product.seller!.businessName}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: WebColors.muted,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const Divider(height: 28),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  formatMoney(price),
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    color: WebColors.text,
                  ),
                ),
                if (compare != null && compare > price) ...[
                  const SizedBox(width: 10),
                  Text(
                    formatMoney(compare),
                    style: const TextStyle(
                      fontSize: 15,
                      color: WebColors.muted,
                      decoration: TextDecoration.lineThrough,
                    ),
                  ),
                ],
                if (discount > 0) ...[
                  const SizedBox(width: 10),
                  WebTag(
                    label: '$discount% OFF',
                    color: WebColors.success,
                    background: const Color(0xFFDCFCE7),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 4),
            const Text(
              'Inclusive of all taxes',
              style: TextStyle(fontSize: 12, color: WebColors.muted),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(
                  inStock
                      ? Icons.check_circle_rounded
                      : Icons.cancel_rounded,
                  size: 17,
                  color: inStock ? WebColors.success : WebColors.danger,
                ),
                const SizedBox(width: 6),
                Text(
                  inStock
                      ? (maxQty > 0
                          ? 'In stock ($maxQty available)'
                          : 'In stock')
                      : 'Out of stock',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: inStock ? WebColors.success : WebColors.danger,
                  ),
                ),
              ],
            ),
            if (product.variants.isNotEmpty) ...[
              const SizedBox(height: 16),
              const Text(
                'Choose option',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: WebColors.text,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: product.variants.map((v) {
                  final selected = variant?.id == v.id;
                  final disabled = v.stock <= 0;
                  return ChoiceChip(
                    label: Text(
                      v.name ?? 'Option',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: selected ? WebColors.navy : WebColors.text,
                      ),
                    ),
                    selected: selected,
                    selectedColor: WebColors.amberSoft,
                    onSelected: disabled
                        ? null
                        : (_) => controller.selectVariant(v),
                  );
                }).toList(),
              ),
            ],
            if (!inStock) ...[
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 44,
                child: OutlinedButton.icon(
                  onPressed: controller.isTogglingStockAlert.value
                      ? null
                      : controller.toggleStockAlert,
                  icon: Icon(
                    controller.stockAlertSubscribed.value
                        ? Icons.notifications_active_rounded
                        : Icons.notifications_none_rounded,
                    size: 18,
                  ),
                  label: Text(
                    controller.stockAlertSubscribed.value
                        ? 'Alert set - we will notify you'
                        : 'Notify me when back in stock',
                  ),
                ),
              ),
            ] else ...[
              const SizedBox(height: 16),
              Row(
                children: [
                  const Text(
                    'Quantity',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: WebColors.text,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    decoration: BoxDecoration(
                      border: Border.all(color: WebColors.line),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: controller.quantity.value > 1
                              ? controller.decrementQuantity
                              : null,
                          icon: const Icon(Icons.remove_rounded, size: 18),
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                        ),
                        Text(
                          '${controller.quantity.value}',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        IconButton(
                          onPressed: controller.quantity.value < maxQty
                              ? controller.incrementQuantity
                              : null,
                          icon: const Icon(Icons.add_rounded, size: 18),
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: FilledButton.icon(
                        onPressed: controller.isAddingToCart.value
                            ? null
                            : onAddToCart,
                        icon: const Icon(Icons.shopping_cart_outlined, size: 19),
                        label: Text(
                          controller.isAddingToCart.value
                              ? 'Adding...'
                              : 'Add to cart',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: WebColors.amber,
                          foregroundColor: WebColors.navy,
                          textStyle: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: controller.isAddingToCart.value
                            ? null
                            : onBuyNow,
                        icon: const Icon(Icons.flash_on_rounded, size: 19),
                        label: const Text('Buy now'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: WebColors.indigo,
                          side: const BorderSide(color: WebColors.indigo),
                          textStyle: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: controller.toggleWishlist,
                icon: Icon(
                  wishlisted
                      ? Icons.favorite_rounded
                      : Icons.favorite_border_rounded,
                  size: 18,
                  color: wishlisted ? WebColors.danger : WebColors.muted,
                ),
                label: Text(
                  wishlisted ? 'Saved to wishlist' : 'Save to wishlist',
                  style: TextStyle(
                    color: wishlisted ? WebColors.danger : WebColors.muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
            const Divider(height: 26),
            const Row(
              children: [
                _Perk(icon: Icons.local_shipping_outlined, label: 'Fast delivery'),
                _Perk(icon: Icons.verified_outlined, label: 'Verified seller'),
                _Perk(icon: Icons.receipt_long_outlined, label: 'GST invoice'),
              ],
            ),
          ],
        );
      }),
    );
  }
}

class _Perk extends StatelessWidget {
  const _Perk({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: WebColors.muted),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: WebColors.muted),
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailsSection extends StatelessWidget {
  const _DetailsSection({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final description = product.description?.trim() ?? '';
    final specs = product.specifications
        .where((s) => s.label.trim().isNotEmpty)
        .toList();
    final attributes = <MapEntry<String, String>>[];
    if (specs.isEmpty && product.attributes != null) {
      product.attributes!.forEach((key, value) {
        if (value != null && '$value'.trim().isNotEmpty) {
          attributes.add(MapEntry(key, '$value'));
        }
      });
    }

    if (description.isEmpty && specs.isEmpty && attributes.isEmpty) {
      return const SizedBox.shrink();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final descriptionPanel = WebPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Product description',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: WebColors.text,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                description.isEmpty ? 'No description available.' : description,
                style: const TextStyle(
                  fontSize: 13.5,
                  height: 1.6,
                  color: WebColors.text,
                ),
              ),
            ],
          ),
        );
        final specPanel = WebPanel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Specifications',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  color: WebColors.text,
                ),
              ),
              const SizedBox(height: 10),
              if (specs.isEmpty && attributes.isEmpty)
                const Text(
                  'No specifications listed for this product.',
                  style: TextStyle(fontSize: 13, color: WebColors.muted),
                )
              else
                for (final entry in (specs.isNotEmpty
                    ? specs
                        .map(
                          (s) => MapEntry(
                            s.label,
                            s.displayValue.isNotEmpty
                                ? s.displayValue
                                : '${s.value ?? ''}',
                          ),
                        )
                        .toList()
                    : attributes))
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 140,
                          child: Text(
                            entry.key,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: WebColors.muted,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            entry.value,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: WebColors.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
            ],
          ),
        );

        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: descriptionPanel),
              const SizedBox(width: 20),
              Expanded(flex: 5, child: specPanel),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            descriptionPanel,
            const SizedBox(height: 16),
            specPanel,
          ],
        );
      },
    );
  }
}

class _ReviewsSection extends StatelessWidget {
  const _ReviewsSection({required this.controller});

  final ProductDetailController controller;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final stats = controller.reviewStats.value;
      final reviews = controller.reviews;
      if (stats == null && reviews.isEmpty) return const SizedBox.shrink();
      final dateFormat = DateFormat('dd MMM yyyy');
      return WebPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Customer reviews',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: WebColors.text,
                    ),
                  ),
                ),
                if (stats != null)
                  Row(
                    children: [
                      const Icon(
                        Icons.star_rounded,
                        size: 18,
                        color: WebColors.amber,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${stats.average.toStringAsFixed(1)} out of 5 (${stats.total})',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: WebColors.text,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (reviews.isEmpty)
              const Text(
                'No reviews yet. Reviews appear after customers receive the product.',
                style: TextStyle(fontSize: 13, color: WebColors.muted),
              )
            else
              for (final ReviewModel review in reviews)
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: const BoxDecoration(
                    border: Border(bottom: BorderSide(color: WebColors.line)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            review.userName ?? 'Customer',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: WebColors.text,
                            ),
                          ),
                          const SizedBox(width: 8),
                          WebTag(
                            label: '${review.rating.toStringAsFixed(1)} ★',
                            color: WebColors.navy,
                            background: WebColors.amberSoft,
                          ),
                          if (review.isVerifiedPurchase) ...[
                            const SizedBox(width: 8),
                            const WebTag(
                              label: 'Verified buyer',
                              color: WebColors.success,
                              background: Color(0xFFDCFCE7),
                            ),
                          ],
                          const Spacer(),
                          if (review.createdAt != null)
                            Text(
                              dateFormat.format(review.createdAt!.toLocal()),
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: WebColors.muted,
                              ),
                            ),
                        ],
                      ),
                      if ((review.title ?? '').isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Text(
                          review.title!,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: WebColors.text,
                          ),
                        ),
                      ],
                      if ((review.comment ?? '').isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          review.comment!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: WebColors.text,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
          ],
        ),
      );
    });
  }
}

class _DetailSkeleton extends StatelessWidget {
  const _DetailSkeleton();

  @override
  Widget build(BuildContext context) {
    return const WebContainer(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: 6, child: WebSkeleton(height: 440, radius: 16)),
          SizedBox(width: 24),
          Expanded(
            flex: 5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                WebSkeleton(height: 28, width: 320),
                SizedBox(height: 14),
                WebSkeleton(height: 16, width: 180),
                SizedBox(height: 20),
                WebSkeleton(height: 34, width: 160),
                SizedBox(height: 20),
                WebSkeleton(height: 48),
                SizedBox(height: 12),
                WebSkeleton(height: 48),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
