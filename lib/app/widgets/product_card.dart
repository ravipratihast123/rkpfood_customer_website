import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../core/utils/formatters.dart';
import '../data/models/product_model.dart';
import '../modules/cart/cart_controller.dart';
import '../modules/wishlist/wishlist_controller.dart';
import '../routes/app_routes.dart';
import '../theme/app_colors.dart';
import 'press_scale.dart';

/// Premium product tile used across Home, listings, search and wishlist.
///
/// Cart and wishlist state is read from the app-wide [CartController] and
/// [WishlistController] so every card on screen updates the moment an API call
/// succeeds.
class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.product,
    this.width,
    this.heroEnabled = true,
  });

  final ProductModel product;
  final double? width;
  final bool heroEnabled;

  CartController? get _cart =>
      Get.isRegistered<CartController>() ? Get.find<CartController>() : null;

  void _openDetail() {
    Get.toNamed(
      AppRoutes.productDetail,
      arguments: {'productId': product.id},
      parameters: product.id == null ? null : {'productId': product.id!},
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? palette.border.withValues(alpha: 0.9)
              : palette.border.withValues(alpha: 0.85),
        ),
        boxShadow: AppColors.softShadow(Theme.of(context).brightness),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildImage(context, isDark)),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    product.name ?? 'Product',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.25,
                      fontWeight: FontWeight.w600,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  _buildRating(context),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                formatMoney(product.price),
                                maxLines: 1,
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.25,
                                  color: palette.textPrimary,
                                ),
                              ),
                            ),
                            if (product.hasDiscount)
                              Text(
                                formatMoney(product.compareAtPrice ?? 0),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: palette.textHint,
                                  decoration: TextDecoration.lineThrough,
                                  decorationColor: palette.textHint,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _buildAddButton(context),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return SizedBox(
      width: width,
      child: PressScale(
        onTap: _openDetail,
        scale: 0.975,
        child: card,
      ),
    );
  }

  Widget _buildImage(BuildContext context, bool isDark) {
    final palette = context.palette;
    final image = product.mainImage;

    final imageWidget = image.isNotEmpty
        ? CachedNetworkImage(
            imageUrl: image,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
            fadeInDuration: const Duration(milliseconds: 180),
            memCacheWidth: 420,
            placeholder: (_, __) => _ImagePlaceholder(
              color: palette.surfaceAlt,
            ),
            errorWidget: (_, __, ___) => _ImagePlaceholder(
              color: palette.surfaceAlt,
              icon: Icons.image_not_supported_outlined,
            ),
          )
        : _ImagePlaceholder(
            color: palette.surfaceAlt,
            icon: Icons.image_outlined,
          );

    return Container(
      color: palette.surfaceSunken.withValues(alpha: isDark ? 0.55 : 0.72),
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (heroEnabled && product.id != null)
            Hero(
              tag: 'product-${product.id}',
              child: Material(
                type: MaterialType.transparency,
                child: imageWidget,
              ),
            )
          else
            imageWidget,

          // Soft top & bottom gradient scrims keep badges legible on any image.
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: const [0.0, 0.38, 0.75, 1.0],
                    colors: [
                      Colors.black.withValues(alpha: isDark ? 0.34 : 0.16),
                      Colors.transparent,
                      Colors.transparent,
                      Colors.black.withValues(alpha: isDark ? 0.24 : 0.08),
                    ],
                  ),
                ),
              ),
            ),
          ),

          if (product.hasDiscount)
            Positioned(
              top: 8,
              left: 8,
              child: _Pill(
                label: '${product.discountPercentage}% OFF',
                background: AppColors.discount,
                gradient: const LinearGradient(
                  colors: [AppColors.discount, Color(0xFFF97316)],
                ),
                foreground: Colors.white,
              ),
            )
          else if (product.isFeatured)
            const Positioned(
              top: 8,
              left: 8,
              child: _Pill(
                label: 'FEATURED',
                background: AppColors.primary,
                gradient: LinearGradient(
                  colors: [AppColors.primary, AppColors.primaryLight],
                ),
                foreground: Colors.white,
              ),
            ),

          Positioned(
            top: 7,
            right: 7,
            child: _WishlistButton(product: product),
          ),

          if (!product.isInStock)
            Positioned.fill(
              child: Container(
                color: Colors.black.withValues(alpha: 0.44),
                alignment: Alignment.center,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'OUT OF STOCK',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.4,
                    ),
                  ),
                ),
              ),
            )
          else if (product.stock <= 5)
            Positioned(
              bottom: 8,
              left: 8,
              child: _Pill(
                label: 'Only ${product.stock} left',
                background: isDark
                    ? palette.surface.withValues(alpha: 0.92)
                    : Colors.white.withValues(alpha: 0.94),
                foreground: AppColors.discount,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRating(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    if (product.rating <= 0 && product.reviewCount <= 0) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
        decoration: BoxDecoration(
          color: palette.primarySoft,
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Text(
          'New arrival',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
      );
    }

    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: palette.ratingSoft,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.star_rounded,
                  size: 12, color: AppColors.starFilled),
              const SizedBox(width: 2),
              Text(
                product.rating.toStringAsFixed(1),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? const Color(0xFFFBBF24)
                      : const Color(0xFF8A5A00),
                ),
              ),
            ],
          ),
        ),
        if (product.reviewCount > 0) ...[
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              '(${formatCount(product.reviewCount)})',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                color: palette.textHint,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildAddButton(BuildContext context) {
    final cart = _cart;
    final palette = context.palette;

    if (cart == null) return const SizedBox.shrink();

    return Obx(() {
      final pending = cart.isPending(product.id);
      final inCart = cart.quantityOf(product.id);
      final enabled = product.isInStock && !pending;

      return AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 36,
        constraints: const BoxConstraints(minWidth: 36),
        decoration: BoxDecoration(
          color: !product.isInStock
              ? palette.surfaceAlt
              : inCart > 0
                  ? palette.primarySoft
                  : AppColors.primary,
          borderRadius: BorderRadius.circular(11),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(11),
            onTap: enabled
                ? () {
                    HapticFeedback.lightImpact();
                    cart.addToCart(productId: product.id!);
                  }
                : null,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: inCart > 0 ? 10 : 0),
              child: Center(
                widthFactor: 1,
                child: pending
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : inCart > 0
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.check_rounded,
                                  size: 15, color: AppColors.primary),
                              const SizedBox(width: 3),
                              Text(
                                '$inCart',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.primary,
                                ),
                              ),
                            ],
                          )
                        : Icon(
                            Icons.add_shopping_cart_rounded,
                            size: 17,
                            color: product.isInStock
                                ? Colors.white
                                : palette.textHint,
                          ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

class _WishlistButton extends StatelessWidget {
  const _WishlistButton({required this.product});

  final ProductModel product;

  @override
  Widget build(BuildContext context) {
    final wishlist = Get.isRegistered<WishlistController>()
        ? Get.find<WishlistController>()
        : null;
    final palette = context.palette;

    if (wishlist == null) return const SizedBox.shrink();

    return Obx(() {
      final active = wishlist.isWishlisted(product.id);
      final pending = wishlist.isPending(product.id);

      return GestureDetector(
        onTap: () {
          HapticFeedback.selectionClick();
          wishlist.toggleWishlist(product.id);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Theme.of(context).brightness == Brightness.dark
                ? palette.surface.withValues(alpha: 0.92)
                : Colors.white.withValues(alpha: 0.95),
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.14),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: pending
              ? const Padding(
                  padding: EdgeInsets.all(9),
                  child: CircularProgressIndicator(
                    strokeWidth: 1.8,
                    color: AppColors.primary,
                  ),
                )
              : AnimatedScale(
                  scale: active ? 1.12 : 1,
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  child: Icon(
                    active ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    size: 17,
                    color: active ? AppColors.discount : palette.textSecondary,
                  ),
                ),
        ),
      );
    });
  }
}

class _ImagePlaceholder extends StatelessWidget {
  const _ImagePlaceholder({required this.color, this.icon});

  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color,
      alignment: Alignment.center,
      child: icon == null
          ? const SizedBox.shrink()
          : Icon(icon, size: 28, color: context.palette.textHint),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.background,
    required this.foreground,
    this.gradient,
  });

  final String label;
  final Color background;
  final Color foreground;
  final Gradient? gradient;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: gradient == null ? background : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(7),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        label,
        style: TextStyle(
          color: foreground,
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}
