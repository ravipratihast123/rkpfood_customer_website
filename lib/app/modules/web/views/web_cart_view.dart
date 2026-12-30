import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/formatters.dart';
import '../../../data/models/cart_model.dart';
import '../../../routes/app_routes.dart';
import '../../auth/auth_controller.dart';
import '../../cart/cart_controller.dart';
import '../widgets/web_shell.dart';
import '../widgets/web_theme.dart';

/// Website shopping cart page. Uses the app-wide CartController.
class WebCartView extends GetView<CartController> {
  const WebCartView({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = Get.isRegistered<AuthController>()
        ? Get.find<AuthController>()
        : null;

    return WebShell(
      child: WebContainer(
        child: Obx(() {
          final cart = controller.cart.value;
          final loggedIn = auth == null || auth.isLoggedIn;

          if (!loggedIn && cart == null) {
            return WebEmptyState(
              icon: Icons.lock_outline_rounded,
              title: 'Sign in to view your cart',
              subtitle:
                  'Your cart is saved to your account and stays in sync on every device.',
              actionLabel: 'Sign in',
              onAction: () => Get.toNamed(AppRoutes.login),
            );
          }

          if (controller.isLoading.value && cart == null) {
            return const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 7, child: WebSkeleton(height: 320, radius: 16)),
                SizedBox(width: 20),
                Expanded(flex: 3, child: WebSkeleton(height: 240, radius: 16)),
              ],
            );
          }

          if ((controller.errorMessage.value).isNotEmpty && cart == null) {
            return WebErrorState(
              message: controller.errorMessage.value,
              onRetry: () => controller.loadCart(),
            );
          }

          if (cart == null || cart.items.isEmpty) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WebEmptyState(
                  icon: Icons.shopping_cart_outlined,
                  title: 'Your cart is empty',
                  subtitle:
                      'Add products to your cart and they will appear here.',
                  actionLabel: 'Start shopping',
                  onAction: () => Get.toNamed(AppRoutes.products),
                ),
                if (cart != null && cart.savedItems.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  _SavedForLater(
                    items: cart.savedItems,
                    onMoveToCart: controller.moveToCart,
                    onRemove: controller.removeSavedItem,
                  ),
                ],
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const WebSectionTitle(
                title: 'Shopping cart',
                subtitle: 'Review your items before checkout',
              ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final stacked = constraints.maxWidth < 900;
                  final itemsPanel = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      WebPanel(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 6,
                        ),
                        child: Column(
                          children: [
                            for (final item in cart.items)
                              _CartItemRow(
                                item: item,
                                pending: controller.isPending(item.productId),
                                onDecrement: () => controller.updateQuantity(
                                  item.productId ?? '',
                                  item.quantity - 1,
                                  variantId: item.variantId,
                                ),
                                onIncrement: () => controller.updateQuantity(
                                  item.productId ?? '',
                                  item.quantity + 1,
                                  variantId: item.variantId,
                                ),
                                onRemove: () => controller.removeItem(
                                  item.productId ?? '',
                                  variantId: item.variantId,
                                ),
                                onSaveForLater: () => item.id != null
                                    ? controller.saveForLater(item.id!)
                                    : null,
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          TextButton.icon(
                            onPressed: () => Get.toNamed(AppRoutes.products),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              size: 17,
                            ),
                            label: const Text('Continue shopping'),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: controller.isUpdating.value
                                ? null
                                : controller.clearCart,
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              size: 17,
                              color: WebColors.danger,
                            ),
                            label: const Text(
                              'Clear cart',
                              style: TextStyle(color: WebColors.danger),
                            ),
                          ),
                        ],
                      ),
                      if (cart.savedItems.isNotEmpty) ...[
                        const SizedBox(height: 18),
                        _SavedForLater(
                          items: cart.savedItems,
                          onMoveToCart: controller.moveToCart,
                          onRemove: controller.removeSavedItem,
                        ),
                      ],
                    ],
                  );
                  final summary = _CartSummary(cart: cart);
                  if (stacked) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        itemsPanel,
                        const SizedBox(height: 18),
                        summary,
                      ],
                    );
                  }
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 7, child: itemsPanel),
                      const SizedBox(width: 20),
                      Expanded(flex: 3, child: summary),
                    ],
                  );
                },
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _CartItemRow extends StatelessWidget {
  const _CartItemRow({
    required this.item,
    required this.pending,
    required this.onDecrement,
    required this.onIncrement,
    required this.onRemove,
    required this.onSaveForLater,
  });

  final CartItemModel item;
  final bool pending;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final VoidCallback onRemove;
  final VoidCallback onSaveForLater;

  @override
  Widget build(BuildContext context) {
    final product = item.product;
    final image = product?.mainImage ?? '';
    final name = product?.name ?? 'Product';
    final variantName = item.variant is Map
        ? (item.variant!['name'] ?? '').toString()
        : '';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: WebColors.line)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              onTap: () {
                final id = item.productId ?? product?.id;
                if (id != null && id.isNotEmpty) {
                  Get.toNamed('/product/$id', arguments: {'productId': id});
                }
              },
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                  width: 86,
                  height: 86,
                  child: image.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: image,
                          fit: BoxFit.cover,
                          memCacheWidth: 220,
                          errorWidget: (_, __, ___) =>
                              const ColoredBox(color: Color(0xFFF1F5F9)),
                        )
                      : const ColoredBox(
                          color: Color(0xFFF1F5F9),
                          child: Icon(
                            Icons.image_outlined,
                            color: WebColors.muted,
                          ),
                        ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: WebColors.text,
                  ),
                ),
                if (variantName.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Option: $variantName',
                    style: const TextStyle(
                      fontSize: 12,
                      color: WebColors.muted,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  formatMoney(item.price),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: WebColors.text,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: WebColors.line),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          InkWell(
                            onTap: pending ? null : onDecrement,
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(Icons.remove_rounded, size: 16),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              '${item.quantity}',
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          InkWell(
                            onTap: pending ? null : onIncrement,
                            child: const Padding(
                              padding: EdgeInsets.all(6),
                              child: Icon(Icons.add_rounded, size: 16),
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      onPressed: pending ? null : onSaveForLater,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        minimumSize: const Size(0, 30),
                      ),
                      child: const Text(
                        'Save for later',
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ),
                    TextButton(
                      onPressed: pending ? null : onRemove,
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        minimumSize: const Size(0, 30),
                        foregroundColor: WebColors.danger,
                      ),
                      child: const Text(
                        'Remove',
                        style: TextStyle(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formatMoney(item.subtotal),
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: WebColors.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _SavedForLater extends StatelessWidget {
  const _SavedForLater({
    required this.items,
    required this.onMoveToCart,
    required this.onRemove,
  });

  final List<CartItemModel> items;
  final Future<void> Function(String itemId) onMoveToCart;
  final Future<void> Function(String itemId) onRemove;

  @override
  Widget build(BuildContext context) {
    return WebPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Saved for later',
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: WebColors.text,
            ),
          ),
          const SizedBox(height: 10),
          for (final item in items)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: SizedBox(
                      width: 56,
                      height: 56,
                      child: (item.product?.mainImage ?? '').isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: item.product!.mainImage,
                              fit: BoxFit.cover,
                              memCacheWidth: 140,
                            )
                          : const ColoredBox(
                              color: Color(0xFFF1F5F9),
                              child: Icon(
                                Icons.image_outlined,
                                color: WebColors.muted,
                                size: 20,
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item.product?.name ?? 'Product',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: WebColors.text,
                          ),
                        ),
                        Text(
                          formatMoney(item.price),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            color: WebColors.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed:
                        item.id == null ? null : () => onMoveToCart(item.id!),
                    child: const Text('Move to cart'),
                  ),
                  IconButton(
                    tooltip: 'Remove',
                    onPressed: item.id == null ? null : () => onRemove(item.id!),
                    icon: const Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: WebColors.muted,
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

class _CartSummary extends StatelessWidget {
  const _CartSummary({required this.cart});

  final CartModel cart;

  @override
  Widget build(BuildContext context) {
    return WebPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Order summary',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: WebColors.text,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Items (${cart.totalItems})',
                  style: const TextStyle(fontSize: 13.5, color: WebColors.muted),
                ),
              ),
              Text(
                formatMoney(cart.totalAmount),
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: WebColors.text,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Row(
            children: [
              Expanded(
                child: Text(
                  'Delivery',
                  style: TextStyle(fontSize: 13.5, color: WebColors.muted),
                ),
              ),
              Text(
                'Calculated at checkout',
                style: TextStyle(fontSize: 12, color: WebColors.muted),
              ),
            ],
          ),
          const Divider(height: 24),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Subtotal',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: WebColors.text,
                  ),
                ),
              ),
              Text(
                formatMoney(cart.totalAmount),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: WebColors.text,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 46,
            child: FilledButton(
              onPressed: cart.items.isEmpty
                  ? null
                  : () => Get.toNamed(AppRoutes.checkout),
              style: FilledButton.styleFrom(
                backgroundColor: WebColors.amber,
                foregroundColor: WebColors.navy,
                textStyle: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              child: const Text('Proceed to checkout'),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Secure payments with Razorpay, Wallet and Cash on Delivery.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: WebColors.muted),
          ),
        ],
      ),
    );
  }
}
