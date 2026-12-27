import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/utils/formatters.dart';
import '../../data/models/cart_model.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../widgets/quantity_stepper.dart';
import '../../widgets/shimmer_loading.dart';
import 'cart_controller.dart';

class CartView extends GetView<CartController> {
  const CartView({super.key});

  @override
  Widget build(BuildContext context) {

    return Scaffold(
      appBar: AppBar(
        title: Obx(
          () => Text(
            controller.itemCount > 0
                ? 'My cart (${controller.itemCount})'
                : 'My cart',
          ),
        ),
        actions: [
          Obx(
            () => (controller.cart.value?.items.isNotEmpty ?? false)
                ? TextButton(
                    onPressed: () => _confirmClear(context),
                    child: const Text(
                      'Clear',
                      style: TextStyle(color: AppColors.error),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) return const ShimmerListLoading();

        if (controller.errorMessage.value.isNotEmpty &&
            (controller.cart.value?.items.isEmpty ?? true)) {
          return AppErrorView(
            message: controller.errorMessage.value,
            onRetry: () => controller.loadCart(),
          );
        }

        final cart = controller.cart.value;
        if (cart == null ||
            (cart.items.isEmpty && cart.savedItems.isEmpty)) {
          return EmptyStateWidget(
            icon: Icons.shopping_bag_outlined,
            title: 'Your cart is empty',
            subtitle:
                'Browse the store and add products you like to your cart.',
            buttonText: 'Start shopping',
            onPressed: () => Get.offAllNamed(AppRoutes.main),
          );
        }

        final hasItems = cart.items.isNotEmpty;
        final hasSaved = cart.savedItems.isNotEmpty;
        final extra = (hasItems ? 1 : 0) + (hasSaved ? 1 : 0);

        return Column(
          children: [
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => controller.loadCart(),
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  itemCount: cart.items.length + extra,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    if (index < cart.items.length) {
                      return _CartItemTile(
                        item: cart.items[index],
                        controller: controller,
                      );
                    }
                    var cursor = index - cart.items.length;
                    if (hasItems) {
                      if (cursor == 0) return _buildDeliveryNote(context);
                      cursor -= 1;
                    }
                    if (hasSaved && cursor == 0) {
                      return _buildSavedSection(context, cart);
                    }
                    return const SizedBox.shrink();
                  },
                ),
              ),
            ),
            if (hasItems) _buildSummary(context, cart),
          ],
        );
      }),
    );
  }

  Widget _buildSavedSection(BuildContext context, CartModel cart) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 8, bottom: 4),
          child: Text(
            'Saved for later (${cart.savedItems.length})',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
        ),
        ...cart.savedItems.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _SavedItemTile(item: item, controller: controller),
          ),
        ),
      ],
    );
  }

  Widget _buildDeliveryNote(BuildContext context) {
    final palette = context.palette;
    final freeDelivery = (controller.cart.value?.totalAmount ?? 0) > 50000;

    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surfaceAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Icon(
            freeDelivery
                ? Icons.local_shipping_rounded
                : Icons.local_shipping_outlined,
            size: 18,
            color: freeDelivery ? AppColors.success : palette.textSecondary,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              freeDelivery
                  ? 'Your order qualifies for free delivery.'
                  : 'Add ${formatMoney(50000 - (controller.cart.value?.totalAmount ?? 0))} more for free delivery.',
              style: TextStyle(fontSize: 12, color: palette.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummary(BuildContext context, CartModel cart) {
    final palette = context.palette;
    final savings = cart.items.fold<int>(0, (sum, item) {
      final price = item.product?.price ?? item.price;
      final compareAt = item.product?.compareAtPrice ?? price;
      return sum +
          ((compareAt > price ? compareAt - price : 0) * item.quantity);
    });

    return Container(
      padding: EdgeInsets.fromLTRB(
        18,
        14,
        18,
        14 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.border)),
        boxShadow: AppColors.softShadow(Theme.of(context).brightness),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (savings > 0)
            Row(
              children: [
                const Icon(Icons.local_offer_rounded,
                    size: 14, color: AppColors.success),
                const SizedBox(width: 6),
                Text(
                  'You save ${formatMoney(savings)} on this order',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.success,
                  ),
                ),
              ],
            ),
          if (savings > 0) const SizedBox(height: 10),
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Total (${cart.totalItems} item${cart.totalItems == 1 ? '' : 's'})',
                    style: TextStyle(
                        fontSize: 11.5, color: palette.textSecondary),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatMoney(cart.totalAmount),
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.4,
                      color: palette.textPrimary,
                    ),
                  ),
                ],
              ),
              const Spacer(),
              ElevatedButton(
                onPressed: controller.proceedToCheckout,
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(170, 54),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Checkout'),
                    SizedBox(width: 6),
                    Icon(Icons.arrow_forward_rounded, size: 17),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear cart?'),
        content: const Text('All items will be removed from your cart.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Clear',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirmed == true) await controller.clearCart();
  }
}

class _CartItemTile extends StatelessWidget {
  const _CartItemTile({required this.item, required this.controller});

  final CartItemModel item;
  final CartController controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final product = item.product;
    final pending = controller.isPending(item.productId);
    final variantLabel = item.variant?.values.whereType<Object>().join(' · ');

    return Dismissible(
      key: ValueKey('cart-${item.id ?? item.productId}'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => controller.removeItem(
        item.productId ?? '',
        variantId: item.variantId,
      ),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Icon(Icons.delete_outline_rounded,
            color: AppColors.error),
      ),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: palette.border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            GestureDetector(
              onTap: product?.id == null
                  ? null
                  : () => Get.toNamed(
                        AppRoutes.productDetail,
                        arguments: {'productId': product!.id},
                        parameters: {'productId': product.id!},
                      ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox(
                  width: 82,
                  height: 96,
                  child: product?.mainImage.isNotEmpty == true
                      ? CachedNetworkImage(
                          imageUrl: product!.mainImage,
                          fit: BoxFit.cover,
                          memCacheWidth: 240,
                          placeholder: (_, __) =>
                              Container(color: palette.surfaceAlt),
                          errorWidget: (_, __, ___) => Container(
                            color: palette.surfaceAlt,
                            child: Icon(Icons.image_outlined,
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
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Text(
                          product?.name ?? 'Product',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            height: 1.3,
                            fontWeight: FontWeight.w600,
                            color: palette.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      SizedBox(
                        width: 28,
                        height: 28,
                        child: IconButton(
                          padding: EdgeInsets.zero,
                          iconSize: 17,
                          tooltip: 'Remove',
                          icon: Icon(Icons.close_rounded,
                              color: palette.textHint),
                          onPressed: () => controller.removeItem(
                            item.productId ?? '',
                            variantId: item.variantId,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (variantLabel != null && variantLabel.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        variantLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 11, color: palette.textSecondary),
                      ),
                    ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatMoney(item.subtotal == 0
                                ? item.price * item.quantity
                                : item.subtotal),
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: palette.textPrimary,
                            ),
                          ),
                          if (product?.hasDiscount == true)
                            Text(
                              formatMoney(
                                (product!.compareAtPrice ?? product.price) *
                                    item.quantity,
                              ),
                              style: TextStyle(
                                fontSize: 10.5,
                                color: palette.textHint,
                                decoration: TextDecoration.lineThrough,
                              ),
                            ),
                        ],
                      ),
                      const Spacer(),
                      pending
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child:
                                  CircularProgressIndicator(strokeWidth: 2),
                            )
                          : QuantityStepper(
                              value: item.quantity,
                              compact: true,
                              max: (product?.stock ?? 99) <= 0
                                  ? 99
                                  : product!.stock,
                              onChanged: (value) => controller.updateQuantity(
                                item.productId ?? '',
                                value,
                                variantId: item.variantId,
                              ),
                            ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: pending
                          ? null
                          : () => controller.saveForLater(
                                item.id ?? item.productId ?? '',
                              ),
                      style: TextButton.styleFrom(
                        padding: EdgeInsets.zero,
                        minimumSize: const Size(0, 28),
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        foregroundColor: AppColors.primary,
                      ),
                      icon: const Icon(Icons.bookmark_border_rounded, size: 15),
                      label: const Text(
                        'Save for later',
                        style: TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600),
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
}

class _SavedItemTile extends StatelessWidget {
  const _SavedItemTile({required this.item, required this.controller});

  final CartItemModel item;
  final CartController controller;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final product = item.product;
    final variantLabel = item.variant?.values.whereType<Object>().join(' · ');
    final savedId = item.id ?? item.productId ?? '';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: product?.id == null
                ? null
                : () => Get.toNamed(
                      AppRoutes.productDetail,
                      arguments: {'productId': product!.id},
                      parameters: {'productId': product.id!},
                    ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: SizedBox(
                width: 70,
                height: 82,
                child: product?.mainImage.isNotEmpty == true
                    ? CachedNetworkImage(
                        imageUrl: product!.mainImage,
                        fit: BoxFit.cover,
                        memCacheWidth: 200,
                        placeholder: (_, __) =>
                            Container(color: palette.surfaceAlt),
                        errorWidget: (_, __, ___) => Container(
                          color: palette.surfaceAlt,
                          child: Icon(Icons.image_outlined,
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
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        product?.name ?? 'Product',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          height: 1.3,
                          fontWeight: FontWeight.w600,
                          color: palette.textPrimary,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        iconSize: 17,
                        tooltip: 'Remove',
                        icon: Icon(Icons.close_rounded,
                            color: palette.textHint),
                        onPressed: () => controller.removeSavedItem(savedId),
                      ),
                    ),
                  ],
                ),
                if (variantLabel != null && variantLabel.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      variantLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 11, color: palette.textSecondary),
                    ),
                  ),
                const SizedBox(height: 6),
                Text(
                  formatMoney(item.price * item.quantity),
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                OutlinedButton.icon(
                  onPressed: () => controller.moveToCart(savedId),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 32),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  icon: const Icon(Icons.add_shopping_cart_rounded, size: 15),
                  label: const Text(
                    'Move to cart',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
