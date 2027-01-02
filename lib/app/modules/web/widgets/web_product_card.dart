import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/formatters.dart';
import '../../../data/models/product_model.dart';
import '../../cart/cart_controller.dart';
import '../../wishlist/wishlist_controller.dart';
import 'web_theme.dart';

/// Professional storefront product card with aligned image slot, discount badge,
/// wishlist toggle, consistent 2-line title height, rating chip, price + MRP,
/// and compact green Add button aligned along the bottom of every row.
class WebProductCard extends StatefulWidget {
  const WebProductCard({super.key, required this.product});

  final ProductModel product;

  @override
  State<WebProductCard> createState() => _WebProductCardState();
}

class _WebProductCardState extends State<WebProductCard> {
  bool _hovered = false;

  ProductModel get product => widget.product;

  CartController? get _cart =>
      Get.isRegistered<CartController>() ? Get.find<CartController>() : null;

  WishlistController? get _wishlist => Get.isRegistered<WishlistController>()
      ? Get.find<WishlistController>()
      : null;

  void _open() {
    final id = product.id;
    if (id == null || id.isEmpty) return;
    Get.toNamed('/product/$id', arguments: {'productId': id});
  }

  Future<void> _addToCart() async {
    final id = product.id;
    final cart = _cart;
    if (id == null || cart == null) return;
    if (product.variants.isNotEmpty) {
      _open();
      return;
    }
    await cart.addToCart(productId: id, quantity: 1);
  }

  Future<void> _toggleWishlist() async {
    final id = product.id;
    final wishlist = _wishlist;
    if (id == null || id.isEmpty || wishlist == null) return;
    await wishlist.toggleWishlist(id);
  }

  @override
  Widget build(BuildContext context) {
    final product = this.product;
    final image = product.mainImage;
    final discount = product.discountPercentage;
    final inStock = product.isInStock;
    final hasVariants = product.variants.isNotEmpty;
    final hasMrp =
        product.compareAtPrice != null && product.compareAtPrice! > product.price;
    final rating = product.rating;
    final brand = (product.brand?.name ?? product.category?.name ?? '').trim();

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: _open,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hovered ? -3 : 0, 0),
          decoration: BoxDecoration(
            color: WebColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _hovered
                  ? WebColors.green.withValues(alpha: 0.45)
                  : WebColors.line,
              width: _hovered ? 1.2 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF142415)
                    .withValues(alpha: _hovered ? 0.11 : 0.045),
                blurRadius: _hovered ? 22 : 10,
                offset: Offset(0, _hovered ? 8 : 3),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Fixed-flex image frame so all cards share the exact same image line.
              Expanded(
                flex: 11,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      color: const Color(0xFFF8FBF8),
                      padding: const EdgeInsets.all(14),
                      child: image.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: image,
                              fit: BoxFit.contain,
                              memCacheWidth: 460,
                              placeholder: (_, __) => Container(
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F6F1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                              errorWidget: (_, __, ___) =>
                                  const _ImageFallback(),
                            )
                          : const _ImageFallback(),
                    ),
                    if (discount > 0)
                      Positioned(
                        top: 10,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: WebColors.green,
                            borderRadius: BorderRadius.circular(6),
                            boxShadow: [
                              BoxShadow(
                                color: WebColors.greenDark
                                    .withValues(alpha: 0.22),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Text(
                            '$discount% OFF',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.25,
                            ),
                          ),
                        ),
                      ),
                    if (_wishlist != null && product.id != null)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Obx(() {
                          final active =
                              _wishlist!.isWishlisted(product.id!);
                          return Material(
                            color: Colors.white.withValues(alpha: 0.92),
                            shape: const CircleBorder(),
                            elevation: active ? 2 : 0.5,
                            child: InkWell(
                              onTap: _toggleWishlist,
                              customBorder: const CircleBorder(),
                              child: SizedBox(
                                width: 32,
                                height: 32,
                                child: Icon(
                                  active
                                      ? Icons.favorite_rounded
                                      : Icons.favorite_border_rounded,
                                  size: 16,
                                  color: active
                                      ? WebColors.offerRed
                                      : WebColors.muted,
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    if (!inStock)
                      Positioned(
                        bottom: 8,
                        left: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3.5,
                          ),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFF142415).withValues(alpha: 0.82),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Out of stock',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const Divider(height: 1, thickness: 1, color: WebColors.line),
              // Balanced bottom content block so titles, prices, and Add buttons align.
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            brand.isNotEmpty ? brand.toUpperCase() : 'FRESH PICK',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                              color: WebColors.muted,
                            ),
                          ),
                        ),
                        if (rating > 0) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: WebColors.greenSoft,
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.star_rounded,
                                  size: 12,
                                  color: WebColors.orange,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  rating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: WebColors.greenDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    // Reserved 2-line height so every card aligns its price row identically.
                    SizedBox(
                      height: 36,
                      child: Text(
                        product.name ?? 'Product',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.3,
                          fontWeight: FontWeight.w700,
                          color: WebColors.text,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                formatMoney(product.price),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16,
                                  height: 1.1,
                                  fontWeight: FontWeight.w900,
                                  color: WebColors.greenDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                hasMrp
                                    ? formatMoney(product.compareAtPrice!)
                                    : ' ',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  height: 1.1,
                                  color: hasMrp
                                      ? WebColors.muted
                                      : Colors.transparent,
                                  decoration: hasMrp
                                      ? TextDecoration.lineThrough
                                      : TextDecoration.none,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Tooltip(
                          message: !inStock
                              ? 'Out of stock'
                              : (hasVariants ? 'Select option' : 'Add to cart'),
                          child: Material(
                            color: inStock
                                ? (_hovered
                                    ? WebColors.greenDark
                                    : WebColors.green)
                                : const Color(0xFFD5DED5),
                            borderRadius: BorderRadius.circular(8),
                            child: InkWell(
                              onTap: inStock ? _addToCart : null,
                              borderRadius: BorderRadius.circular(8),
                              child: Container(
                                height: 34,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                ),
                                alignment: Alignment.center,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      hasVariants
                                          ? Icons.tune_rounded
                                          : Icons.add_shopping_cart_rounded,
                                      color: Colors.white,
                                      size: 15,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      !inStock
                                          ? 'Sold'
                                          : (hasVariants ? 'Options' : 'Add'),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ImageFallback extends StatelessWidget {
  const _ImageFallback();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: WebColors.greenSoft,
        borderRadius: BorderRadius.circular(10),
      ),
      alignment: Alignment.center,
      child: const Icon(
        Icons.eco_outlined,
        size: 38,
        color: WebColors.green,
      ),
    );
  }
}
