import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../core/utils/formatters.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../widgets/shimmer_loading.dart';
import '../cart/cart_controller.dart';
import 'checkout_controller.dart';

class CheckoutView extends GetView<CheckoutController> {
  const CheckoutView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: Obx(() {
        if (controller.isLoading.value) return const ShimmerListLoading();

        return Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  _sectionTitle(context, 'Delivery address'),
                  _buildAddressSection(context),
                  _sectionTitle(context, 'Order items'),
                  _buildOrderSummary(context),
                  _sectionTitle(context, 'Coupon'),
                  _buildCouponSection(context),
                  _sectionTitle(context, 'Payment method'),
                  _buildPaymentMethod(context),
                  _sectionTitle(context, 'Price details'),
                  _buildPriceBreakdown(context),
                ],
              ),
            ),
            _buildBottomBar(context),
          ],
        );
      }),
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 18, 2, 10),
      child: Text(
        title,
        style: Theme.of(context)
            .textTheme
            .titleSmall
            ?.copyWith(fontSize: 13.5, letterSpacing: 0.1),
      ),
    );
  }

  Widget _card(BuildContext context, {required Widget child, Color? color, EdgeInsets? padding}) {
    final palette = context.palette;
    return Container(
      width: double.infinity,
      padding: padding ?? const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color ?? palette.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: child,
    );
  }

  Widget _buildAddressSection(BuildContext context) {
    final palette = context.palette;

    return Obx(() {
      final address = controller.selectedAddress.value;

      if (address == null) {
        return _card(
          context,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'No delivery address selected',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Add an address to continue with your order.',
                style: TextStyle(fontSize: 12, color: palette.textSecondary),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                onPressed: () async {
                  await Get.toNamed(AppRoutes.address);
                  controller.loadAddresses();
                },
                icon: const Icon(Icons.add_location_alt_outlined, size: 18),
                label: const Text('Add address'),
              ),
            ],
          ),
        );
      }

      return _card(
        context,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: palette.primarySoft,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.location_on_rounded,
                  size: 19, color: AppColors.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        address.fullName ?? 'Delivery address',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (address.isDefault) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: palette.successSoft,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'DEFAULT',
                            style: TextStyle(
                              fontSize: 8.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.4,
                              color: AppColors.success,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    address.fullAddress,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.4,
                      color: palette.textSecondary,
                    ),
                  ),
                  if ((address.phone ?? '').isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        address.phone!,
                        style: TextStyle(
                            fontSize: 11.5, color: palette.textSecondary),
                      ),
                    ),
                ],
              ),
            ),
            TextButton(
              onPressed: () async {
                await Get.toNamed(AppRoutes.address);
                controller.loadAddresses();
              },
              child: const Text('Change'),
            ),
          ],
        ),
      );
    });
  }

  Widget _buildOrderSummary(BuildContext context) {
    final palette = context.palette;
    final cart = Get.find<CartController>().cart.value;

    if (cart == null || cart.items.isEmpty) {
      return _card(
        context,
        child: Row(
          children: [
            Icon(Icons.shopping_bag_outlined,
                size: 18, color: palette.textHint),
            const SizedBox(width: 10),
            Text(
              'Your cart is empty',
              style: TextStyle(fontSize: 12.5, color: palette.textSecondary),
            ),
          ],
        ),
      );
    }

    return _card(
      context,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Column(
        children: [
          for (var i = 0; i < cart.items.length; i++) ...[
            Builder(builder: (context) {
              final item = cart.items[i];
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.product?.name ?? 'Product',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Qty: ${item.quantity}',
                            style: TextStyle(
                                fontSize: 11, color: palette.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatMoney(item.subtotal == 0
                          ? item.price * item.quantity
                          : item.subtotal),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              );
            }),
            if (i != cart.items.length - 1)
              Divider(height: 1, color: palette.border),
          ],
        ],
      ),
    );
  }

  Widget _buildCouponSection(BuildContext context) {
    final palette = context.palette;

    return Obx(() {
      if (controller.couponApplied.value) {
        return _card(
          context,
          color: palette.successSoft,
          child: Row(
            children: [
              const Icon(Icons.local_offer_rounded,
                  size: 18, color: AppColors.success),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Coupon ${controller.couponCodeC.text} applied',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'You saved ${formatRupees(controller.couponDiscount.value)}',
                      style: const TextStyle(
                          fontSize: 11.5, color: AppColors.success),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close_rounded, size: 18),
                onPressed: controller.removeCoupon,
              ),
            ],
          ),
        );
      }

      final recommended = controller.availableCoupons
          .firstWhereOrNull((c) => c['recommended'] == true);

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller.couponCodeC,
                  textCapitalization: TextCapitalization.characters,
                  style: const TextStyle(fontSize: 13),
                  decoration: const InputDecoration(
                    hintText: 'Enter coupon code',
                    isDense: true,
                    prefixIcon: Icon(Icons.sell_outlined, size: 18),
                    prefixIconConstraints:
                        BoxConstraints(minWidth: 42, minHeight: 42),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: () => controller.applyCoupon(),
                style: ElevatedButton.styleFrom(minimumSize: const Size(92, 50)),
                child: const Text('Apply'),
              ),
            ],
          ),
          if (controller.couponError.value.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              controller.couponError.value,
              style: const TextStyle(fontSize: 11.5, color: AppColors.error),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            children: [
              if (recommended != null)
                Expanded(
                  child: ActionChip(
                    avatar: const Icon(Icons.auto_awesome_rounded,
                        size: 16, color: AppColors.primary),
                    label: Text(
                      'Best: ${recommended['code']} (Save ${formatMoney((recommended['estimatedDiscount'] as num?)?.toInt() ?? 0)})',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                    ),
                    backgroundColor: palette.primarySoft,
                    onPressed: () => controller.applyCoupon(
                        overrideCode: recommended['code']?.toString()),
                  ),
                )
              else
                const Spacer(),
              TextButton.icon(
                onPressed: () {
                  controller.fetchAvailableCoupons();
                  _openAvailableCouponsSheet(context);
                },
                icon: const Icon(Icons.local_offer_outlined, size: 16),
                label: Text(
                  'View coupons (${controller.availableCoupons.length})',
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),
        ],
      );
    });
  }

  void _openAvailableCouponsSheet(BuildContext context) {
    Get.bottomSheet(
      _AvailableCouponsSheet(controller: controller),
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black54,
    );
  }

  Widget _buildPaymentMethod(BuildContext context) {
    final palette = context.palette;

    return Obx(() {
      final selected = controller.paymentMethod.value;

      Widget option({
        required String value,
        required IconData icon,
        required String title,
        required String subtitle,
      }) {
        final active = selected == value;
        return GestureDetector(
          onTap: () => controller.paymentMethod.value = value,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: palette.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: active ? AppColors.primary : palette.border,
                width: active ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: active ? palette.primarySoft : palette.surfaceAlt,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: active ? AppColors.primary : palette.textSecondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                            fontSize: 11, color: palette.textSecondary),
                      ),
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: active ? AppColors.primary : palette.border,
                      width: active ? 6 : 1.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      }

      return Column(
        children: [
          option(
            value: 'razorpay',
            icon: Icons.credit_card_rounded,
            title: 'Pay online',
            subtitle: 'UPI, cards, wallets and net banking',
          ),
          option(
            value: 'wallet',
            icon: Icons.account_balance_wallet_rounded,
            title: 'Wallet (Main + Promo)',
            subtitle:
                'Main: ${formatRupees(controller.walletBalancePaise.value / 100)} • Promo: ${formatRupees(controller.promoWalletBalancePaise.value / 100)}',
          ),
          if (selected == 'wallet') ...[
            if (controller.promoWalletBalancePaise.value > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: CheckboxListTile(
                  value: controller.usePromoWallet.value,
                  onChanged: (v) => controller.usePromoWallet.value = v ?? true,
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  title: Text(
                    'Use Promotional Cashback (up to ${controller.promoMaxSharePercent.value}% / ${formatRupees(controller.usablePromoPaise / 100)})',
                    style: const TextStyle(fontSize: 12),
                  ),
                ),
              ),
            if (controller.totalUsableForThisOrderPaise <
                controller.finalTotal.round())
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Insufficient wallet balance for this order.',
                        style: TextStyle(
                            fontSize: 11.5, color: AppColors.error),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await Get.toNamed(AppRoutes.wallet);
                        controller.fetchWalletBalance();
                      },
                      child: const Text('Add money'),
                    ),
                  ],
                ),
              ),
          ],
          option(
            value: 'cod',
            icon: Icons.payments_outlined,
            title: 'Cash on delivery',
            subtitle: 'Pay when your order arrives',
          ),
        ],
      );
    });
  }

  Widget _buildPriceBreakdown(BuildContext context) {
    final palette = context.palette;

    Widget row(String label, String value,
        {bool strong = false, Color? color}) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: strong ? 13.5 : 12.5,
                fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
                color: strong ? palette.textPrimary : palette.textSecondary,
              ),
            ),
            const Spacer(),
            Text(
              value,
              style: TextStyle(
                fontSize: strong ? 14.5 : 12.5,
                fontWeight: strong ? FontWeight.w800 : FontWeight.w600,
                color: color ?? palette.textPrimary,
              ),
            ),
          ],
        ),
      );
    }

    return Obx(() {
      final subtotal = controller.cartTotal / 100;
      final discount = controller.couponDiscount.value;
      final shipping = controller.shippingCharge / 100;
      final total = controller.finalTotal / 100;

      return _card(
        context,
        child: Column(
          children: [
            row('Subtotal', formatRupees(subtotal)),
            if (discount > 0)
              row('Coupon discount', '-${formatRupees(discount)}',
                  color: AppColors.success),
            row('Shipping', shipping == 0 ? 'FREE' : formatRupees(shipping),
                color: shipping == 0 ? AppColors.success : null),
            Divider(height: 20, color: palette.border),
            row('Total payable', formatRupees(total), strong: true),
          ],
        ),
      );
    });
  }

  Widget _buildBottomBar(BuildContext context) {
    final palette = context.palette;

    return Container(
      padding: EdgeInsets.fromLTRB(
        18,
        12,
        18,
        12 + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.border)),
        boxShadow: AppColors.softShadow(Theme.of(context).brightness),
      ),
      child: Obx(
        () => Row(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Total',
                  style:
                      TextStyle(fontSize: 11.5, color: palette.textSecondary),
                ),
                Text(
                  formatRupees(controller.finalTotal / 100),
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: palette.textPrimary,
                  ),
                ),
              ],
            ),
            const Spacer(),
            ElevatedButton(
              onPressed:
                  controller.isProcessing.value ? null : controller.placeOrder,
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(176, 54),
              ),
              child: controller.isProcessing.value
                  ? const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.hourglass_top_rounded,
                            size: 16, color: Colors.white),
                        SizedBox(width: 8),
                        Text('Please wait...'),
                      ],
                    )
                  : Text(
                      controller.paymentMethod.value == 'cod'
                          ? 'Place order'
                          : 'Pay now',
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AvailableCouponsSheet extends StatelessWidget {
  const _AvailableCouponsSheet({required this.controller});

  final CheckoutController controller;

  String _discountLabel(Map<String, dynamic> c) {
    final type = c['type']?.toString() ?? 'percentage';
    final value = (c['value'] as num?)?.toInt() ?? 0;
    if (type == 'percentage') return '$value% OFF';
    return '${formatMoney(value)} OFF';
  }

  String _conditionsLine(Map<String, dynamic> c) {
    final cond = Map<String, dynamic>.from(c['conditions'] as Map? ?? {});
    final parts = <String>[];
    final minOrder = (cond['minOrderAmount'] as num?)?.toInt() ?? 0;
    if (minOrder > 0) parts.add('Min order ${formatMoney(minOrder)}');
    final maxDiscount = cond['maxDiscount'];
    if (maxDiscount is num && maxDiscount > 0) {
      parts.add('Up to ${formatMoney(maxDiscount)}');
    }
    final expiry = cond['expiryDate'];
    if (expiry != null) {
      final dt = DateTime.tryParse(expiry.toString())?.toLocal();
      if (dt != null) {
        parts.add('Valid till ${DateFormat('dd MMM yyyy').format(dt)}');
      }
    }
    return parts.join(' • ');
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.85;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
      decoration: BoxDecoration(
        color: context.palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SafeArea(
        top: false,
        child: Obx(() {
          final palette = context.palette;
          final list = controller.availableCoupons;
          final selectedCode = controller.selectedCouponCode.value;
          final selectedCoupon = list.firstWhereOrNull(
            (c) =>
                c['code']?.toString() == selectedCode && c['eligible'] == true,
          );

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 10),
              Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: palette.border,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 12, 4),
                child: Row(
                  children: [
                    const Icon(Icons.local_offer_rounded,
                        size: 20, color: AppColors.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Available Coupons (${list.length})',
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          Text(
                            'Select a coupon, then tap Apply Coupon',
                            style: TextStyle(
                                fontSize: 11.5, color: palette.textSecondary),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                        onPressed: Get.back, icon: const Icon(Icons.close)),
                  ],
                ),
              ),
              Divider(height: 1, color: palette.border),
              Flexible(
                child: controller.isLoadingCoupons.value && list.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.fromLTRB(16, 14, 16, 14),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ShimmerBox(height: 54, radius: 12),
                            SizedBox(height: 10),
                            ShimmerBox(height: 54, radius: 12),
                            SizedBox(height: 10),
                            ShimmerBox(height: 54, radius: 12),
                          ],
                        ),
                      )
                    : list.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.symmetric(vertical: 32),
                            child: Center(
                                child: Text(
                                    'No active coupons available right now.')),
                          )
                        : ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                            itemCount: list.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 10),
                            itemBuilder: (context, idx) {
                              final c = list[idx];
                              final code = c['code']?.toString() ?? '';
                              final eligible = c['eligible'] == true;
                              final rec = c['recommended'] == true;
                              final selected = eligible && selectedCode == code;
                              final desc = (c['description'] ?? '').toString();
                              final condLine = _conditionsLine(c);
                              final savings =
                                  (c['estimatedDiscount'] as num?)?.toInt() ?? 0;

                              return InkWell(
                                borderRadius: BorderRadius.circular(16),
                                onTap: eligible
                                    ? () => controller.selectedCouponCode.value =
                                        code
                                    : null,
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: selected
                                        ? palette.primarySoft.withValues(alpha: 0.55)
                                        : palette.surface,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: selected
                                          ? AppColors.primary
                                          : (rec && eligible
                                              ? AppColors.primary
                                                  .withValues(alpha: 0.45)
                                              : palette.border),
                                      width: selected ? 2 : 1,
                                    ),
                                  ),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Flexible(
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 4),
                                              decoration: BoxDecoration(
                                                color: palette.primarySoft,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                code,
                                                maxLines: 1,
                                                overflow:
                                                    TextOverflow.ellipsis,
                                                style: const TextStyle(
                                                  fontWeight: FontWeight.w800,
                                                  color: AppColors.primary,
                                                  fontSize: 12.5,
                                                ),
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Flexible(
                                            child: Text(
                                              _discountLabel(c),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 13,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          Icon(
                                            selected
                                                ? Icons
                                                    .radio_button_checked_rounded
                                                : Icons
                                                    .radio_button_off_rounded,
                                            size: 22,
                                            color: selected
                                                ? AppColors.primary
                                                : (eligible
                                                    ? palette.textSecondary
                                                    : palette.textHint),
                                          ),
                                        ],
                                      ),
                                      if (rec && eligible) ...[
                                        const SizedBox(height: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 2),
                                          decoration: BoxDecoration(
                                            color: AppColors.primary
                                                .withValues(alpha: 0.12),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: const Text(
                                            'BEST SAVINGS',
                                            style: TextStyle(
                                              fontSize: 9.5,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: 0.4,
                                              color: AppColors.primary,
                                            ),
                                          ),
                                        ),
                                      ],
                                      if (desc.isNotEmpty) ...[
                                        const SizedBox(height: 6),
                                        Text(
                                          desc,
                                          style: TextStyle(
                                              fontSize: 12,
                                              color: palette.textSecondary),
                                        ),
                                      ],
                                      if (condLine.isNotEmpty) ...[
                                        const SizedBox(height: 4),
                                        Text(
                                          condLine,
                                          style: TextStyle(
                                              fontSize: 11,
                                              color: palette.textSecondary),
                                        ),
                                      ],
                                      const SizedBox(height: 6),
                                      Text(
                                        eligible
                                            ? 'You save ${formatMoney(savings)} on this order'
                                            : 'Not eligible: ${c['ineligibleReason']?.toString() ?? 'Conditions not met'}',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                          color: eligible
                                              ? AppColors.success
                                              : AppColors.warning,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
              ),
              Divider(height: 1, color: palette.border),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        selectedCoupon != null
                            ? '${selectedCoupon['code']} selected • Save ${formatMoney((selectedCoupon['estimatedDiscount'] as num?)?.toInt() ?? 0)}'
                            : 'Select an eligible coupon to apply',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selectedCoupon != null
                              ? AppColors.success
                              : palette.textSecondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: selectedCoupon == null
                          ? null
                          : () {
                              final code =
                                  selectedCoupon['code']?.toString();
                              Get.back();
                              controller.applyCoupon(overrideCode: code);
                            },
                      style: ElevatedButton.styleFrom(
                          minimumSize: const Size(132, 46)),
                      child: const Text('Apply Coupon'),
                    ),
                  ],
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}
