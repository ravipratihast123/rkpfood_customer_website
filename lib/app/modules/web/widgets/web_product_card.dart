import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/formatters.dart';
import '../../../data/models/product_model.dart';
import '../../cart/cart_controller.dart';
import 'web_theme.dart';

/// Product tile for the Flutter Web grids with a smooth desktop hover lift.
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

  void _open() {
    final id = product.id;
    if (id == null || id.isEmpty) return;
    Get.toNamed('/product/$id', arguments: {'productId': id});
  }

  Future<void> _addToCart() async {
    final id = product.id;
    final cart = _cart;
    if (id == null || cart == null) return;
    await cart.addToCart(productId: id, quantity: 1);
  }

  @override
  Widget build(BuildContext context) {
    final product = this.product;
    final image = product.mainImage;
    final discount = product.discountPercentage;
    final inStock = product.isInStock;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: _open,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 190),
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(0, _hovered ? -4 : 0, 0),
          decoration: BoxDecoration(
            color: WebColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: _hovered
                  ? WebColors.indigo.withValues(alpha: 0.35)
                  : WebColors.line,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0F172A)
                    .withValues(alpha: _hovered ? 0.13 : 0.04),
                blurRadius: _hovered ? 26 : 12,
                offset: Offset(0, _hovered ? 12 : 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (image.isNotEmpty)
                      CachedNetworkImage(
                        imageUrl: image,
                        fit: BoxFit.cover,
                        memCacheWidth: 420,
                        placeholder: (_, __) => Container(
                          color: const Color(0xFFF1F5F9),
                        ),
                        errorWidget: (_, __, ___) => const _ImageFallback(),
                      )
                    else
                      const _ImageFallback(),
                    if (discount > 0)
                      Positioned(
                        top: 10,
                        left: 10,
                        child: WebTag(
                          label: '$discount% OFF',
                          color: WebColors.danger,
                          background: const Color(0xFFFEE2E2),
                        ),
                      ),
                    if (!inStock)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: WebColors.navy.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Out of stock',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if ((product.brand?.name ?? '').isNotEmpty)
                      Text(
                        product.brand!.name!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: WebColors.indigo,
                        ),
                      ),
                    const SizedBox(height: 2),
                    Text(
                      product.name ?? 'Product',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.3,
                        fontWeight: FontWeight.w600,
                        color: WebColors.text,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Icon(
                          Icons.star_rounded,
                          size: 15,
                          color: WebColors.amber,
                        ),
                        const SizedBox(width: 3),
                        Text(
                          product.rating > 0
                              ? '${product.rating.toStringAsFixed(1)} (${product.reviewCount})'
                              : 'New',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: WebColors.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          formatMoney(product.price),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: WebColors.text,
                          ),
                        ),
                        if (product.compareAtPrice != null &&
                            product.compareAtPrice! > product.price) ...[
                          const SizedBox(width: 6),
                          Text(
                            formatMoney(product.compareAtPrice!),
                            style: const TextStyle(
                              fontSize: 12,
                              color: WebColors.muted,
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      height: 36,
                      child: FilledButton(
                        onPressed: inStock ? _addToCart : null,
                        style: FilledButton.styleFrom(
                          backgroundColor: WebColors.amber,
                          foregroundColor: WebColors.navy,
                          disabledBackgroundColor:
                              const Color(0xFFE2E8F0),
                          disabledForegroundColor: WebColors.muted,
                          padding: EdgeInsets.zero,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        child: Text(inStock ? 'Add to cart' : 'Unavailable'),
                      ),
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
      color: const Color(0xFFF1F5F9),
      alignment: Alignment.center,
      child: const Icon(
        Icons.image_outlined,
        size: 38,
        color: Color(0xFF94A3B8),
      ),
    );
  }
}
