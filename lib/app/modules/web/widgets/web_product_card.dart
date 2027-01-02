import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/formatters.dart';
import '../../../data/models/product_model.dart';
import '../../cart/cart_controller.dart';
import 'web_theme.dart';

/// Product card for the Flutter Web storefront matching the fresh green grocery
/// layout: top-right discount pill, clean studio photo, green price, MRP
/// strikethrough, and compact green add-to-cart icon button.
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
    if (product.variants.isNotEmpty) {
      _open();
      return;
    }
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
                    .withValues(alpha: _hovered ? 0.10 : 0.04),
                blurRadius: _hovered ? 22 : 10,
                offset: Offset(0, _hovered ? 8 : 3),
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
                    Container(
                      color: Colors.white,
                      padding: const EdgeInsets.all(10),
                      child: image.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: image,
                              fit: BoxFit.contain,
                              memCacheWidth: 420,
                              placeholder: (_, __) => Container(
                                color: const Color(0xFFF4F8F4),
                              ),
                              errorWidget: (_, __, ___) =>
                                  const _ImageFallback(),
                            )
                          : const _ImageFallback(),
                    ),
                    if (discount > 0)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: WebColors.green,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '$discount% OFF',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                            ),
                          ),
                        ),
                      ),
                    if (!inStock)
                      Positioned(
                        bottom: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF142415).withValues(alpha: 0.8),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      product.name ?? 'Product',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13.5,
                        height: 1.25,
                        fontWeight: FontWeight.w700,
                        color: WebColors.text,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 2,
                            children: [
                              Text(
                                formatMoney(product.price),
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: WebColors.greenDark,
                                ),
                              ),
                              if (product.compareAtPrice != null &&
                                  product.compareAtPrice! > product.price)
                                Text(
                                  formatMoney(product.compareAtPrice!),
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    color: WebColors.muted,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Tooltip(
                          message: inStock ? 'Add to cart' : 'Out of stock',
                          child: Material(
                            color: inStock
                                ? WebColors.green
                                : const Color(0xFFD5DED5),
                            borderRadius: BorderRadius.circular(8),
                            child: InkWell(
                              onTap: inStock ? _addToCart : null,
                              borderRadius: BorderRadius.circular(8),
                              child: const SizedBox(
                                width: 34,
                                height: 32,
                                child: Icon(
                                  Icons.add_shopping_cart_rounded,
                                  color: Colors.white,
                                  size: 17,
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
        size: 36,
        color: WebColors.green,
      ),
    );
  }
}
