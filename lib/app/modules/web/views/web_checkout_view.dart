import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/utils/formatters.dart';
import '../../../routes/app_routes.dart';
import '../../address/address_controller.dart';
import '../../cart/cart_controller.dart';
import '../../checkout/checkout_controller.dart';
import '../widgets/web_auth_gate.dart';
import '../widgets/web_shell.dart';
import '../widgets/web_theme.dart';

/// Website checkout page. Reuses CheckoutController for addresses, coupons,
/// payment method, Razorpay web checkout and order creation.
class WebCheckoutView extends GetView<CheckoutController> {
  const WebCheckoutView({super.key});

  @override
  Widget build(BuildContext context) {
    return WebShell(
      child: WebAuthGate(
        child: WebContainer(
          child: Obx(() {
            final auth = Get.find<CartController>();
            if (controller.isLoading.value && controller.addresses.isEmpty) {
              return const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 7, child: WebSkeleton(height: 420, radius: 16)),
                  SizedBox(width: 20),
                  Expanded(flex: 3, child: WebSkeleton(height: 300, radius: 16)),
                ],
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const WebSectionTitle(
                  title: 'Checkout',
                  subtitle: 'Confirm your address, payment and order summary',
                ),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final stacked = constraints.maxWidth < 940;
                    final left = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _AddressSection(controller: controller),
                        const SizedBox(height: 18),
                        _PaymentSection(controller: controller),
                        const SizedBox(height: 18),
                        _CouponSection(controller: controller),
                      ],
                    );
                    final right = _OrderSummary(
                      controller: controller,
                      cart: auth,
                    );
                    if (stacked) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [left, const SizedBox(height: 18), right],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 7, child: left),
                        const SizedBox(width: 20),
                        Expanded(flex: 3, child: right),
                      ],
                    );
                  },
                ),
              ],
            );
          }),
        ),
      ),
    );
  }
}

class _AddressSection extends StatelessWidget {
  const _AddressSection({required this.controller});

  final CheckoutController controller;

  Future<void> _openAddAddress(BuildContext context) async {
    final addressController = Get.isRegistered<AddressController>()
        ? Get.find<AddressController>()
        : Get.put(AddressController());
    addressController.resetForm();

    await Get.dialog<void>(
      Dialog(
        insetPadding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560, maxHeight: 680),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(22),
            child: Form(
              key: addressController.formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Add delivery address',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: WebColors.text,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Get.back(),
                        icon: const Icon(Icons.close_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: addressController.fullNameC,
                    decoration: const InputDecoration(labelText: 'Full name'),
                    validator: (v) => (v == null || v.trim().length < 2)
                        ? 'Enter full name'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: addressController.phoneC,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Phone'),
                    validator: (v) {
                      final value = (v ?? '').trim();
                      if (!RegExp(r'^[0-9+\-\s()]{7,20}$').hasMatch(value)) {
                        return 'Enter a valid phone number';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: addressController.addressLine1C,
                    decoration:
                        const InputDecoration(labelText: 'House / street'),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'House and street are required'
                        : null,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: addressController.addressLine2C,
                    decoration: const InputDecoration(
                      labelText: 'Area / landmark (optional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextFormField(
                          controller: addressController.cityC,
                          decoration: const InputDecoration(labelText: 'City'),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'City is required'
                              : null,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: TextFormField(
                          controller: addressController.stateC,
                          decoration: const InputDecoration(labelText: 'State'),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'State is required'
                              : null,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: addressController.pincodeC,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Pincode'),
                    validator: (v) {
                      final value = (v ?? '').trim();
                      if (!RegExp(r'^[0-9]{6}$').hasMatch(value)) {
                        return 'Enter a valid 6 digit pincode';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  Obx(
                    () => SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      value: addressController.isDefault.value,
                      onChanged: (value) =>
                          addressController.isDefault.value = value,
                      title: const Text('Make this my default address'),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Obx(
                    () => SizedBox(
                      height: 46,
                      child: FilledButton(
                        onPressed: addressController.isSaving.value
                            ? null
                            : addressController.saveAddress,
                        style: FilledButton.styleFrom(
                          backgroundColor: WebColors.indigo,
                          foregroundColor: Colors.white,
                        ),
                        child: Text(
                          addressController.isSaving.value
                              ? 'Saving...'
                              : 'Save address',
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    await controller.loadAddresses();
  }

  @override
  Widget build(BuildContext context) {
    return WebPanel(
      child: Obx(() {
        final addresses = controller.addresses;
        final selectedId = controller.selectedAddress.value?.id;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const _StepBadge(step: '1'),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'Delivery address',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: WebColors.text,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _openAddAddress(context),
                  icon: const Icon(Icons.add_rounded, size: 17),
                  label: const Text('Add new'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (addresses.isEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: WebColors.amberSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline_rounded,
                        size: 18, color: WebColors.amber),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Add a delivery address to continue checkout.',
                        style: TextStyle(fontSize: 13, color: WebColors.text),
                      ),
                    ),
                  ],
                ),
              )
            else
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: addresses.map((address) {
                  final selected = selectedId == address.id;
                  return MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => controller.selectAddress(address),
                      child: Container(
                        width: 280,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: selected ? WebColors.amberSoft : WebColors.page,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: selected
                                ? WebColors.amber
                                : WebColors.line,
                            width: selected ? 1.6 : 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(
                                  selected
                                      ? Icons.radio_button_checked_rounded
                                      : Icons.radio_button_off_rounded,
                                  size: 18,
                                  color: selected
                                      ? WebColors.amber
                                      : WebColors.muted,
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    address.fullName ?? 'Address',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: WebColors.text,
                                    ),
                                  ),
                                ),
                                if (address.isDefault)
                                  const WebTag(
                                    label: 'Default',
                                    color: WebColors.success,
                                    background: Color(0xFFDCFCE7),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              address.fullAddress,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: WebColors.muted,
                                height: 1.4,
                              ),
                            ),
                            if ((address.phone ?? '').isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                address.phone!,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: WebColors.text,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
          ],
        );
      }),
    );
  }
}

class _StepBadge extends StatelessWidget {
  const _StepBadge({required this.step});

  final String step;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 26,
      height: 26,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: WebColors.navy,
        shape: BoxShape.circle,
      ),
      child: Text(
        step,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _PaymentSection extends StatelessWidget {
  const _PaymentSection({required this.controller});

  final CheckoutController controller;

  @override
  Widget build(BuildContext context) {
    return WebPanel(
      child: Obx(() {
        final selected = controller.paymentMethod.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                _StepBadge(step: '2'),
                SizedBox(width: 10),
                Text(
                  'Payment method',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: WebColors.text,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _PaymentTile(
              value: 'razorpay',
              selected: selected == 'razorpay',
              icon: Icons.credit_card_rounded,
              title: 'Pay online',
              subtitle: 'UPI, cards, netbanking and wallets via Razorpay',
              onTap: () => controller.paymentMethod.value = 'razorpay',
            ),
            const SizedBox(height: 10),
            _PaymentTile(
              value: 'wallet',
              selected: selected == 'wallet',
              icon: Icons.account_balance_wallet_outlined,
              title: 'Wallet',
              subtitle:
                  'Balance ${formatMoney(controller.walletBalancePaise.value)}'
                  ' + promo ${formatMoney(controller.promoWalletBalancePaise.value)}',
              onTap: () => controller.paymentMethod.value = 'wallet',
            ),
            if (selected == 'wallet' &&
                controller.promoWalletBalancePaise.value > 0) ...[
              const SizedBox(height: 8),
              Obx(
                () => CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: controller.usePromoWallet.value,
                  onChanged: (value) =>
                      controller.usePromoWallet.value = value ?? true,
                  title: const Text(
                    'Use promotional wallet balance',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            _PaymentTile(
              value: 'cod',
              selected: selected == 'cod',
              icon: Icons.local_shipping_outlined,
              title: 'Cash on delivery',
              subtitle: 'Pay in cash or by UPI QR when the order arrives',
              onTap: () => controller.paymentMethod.value = 'cod',
            ),
          ],
        );
      }),
    );
  }
}

class _PaymentTile extends StatelessWidget {
  const _PaymentTile({
    required this.value,
    required this.selected,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final String value;
  final bool selected;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: selected ? WebColors.amberSoft : WebColors.page,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? WebColors.amber : WebColors.line,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Row(
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                size: 18,
                color: selected ? WebColors.amber : WebColors.muted,
              ),
              const SizedBox(width: 10),
              Icon(icon, size: 22, color: WebColors.navy),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: WebColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 12,
                        color: WebColors.muted,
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

class _CouponSection extends StatelessWidget {
  const _CouponSection({required this.controller});

  final CheckoutController controller;

  @override
  Widget build(BuildContext context) {
    return WebPanel(
      child: Obx(() {
        final coupons = controller.availableCoupons;
        final applied = controller.couponApplied.value;
        final selectedCode = controller.selectedCouponCode.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                _StepBadge(step: '3'),
                SizedBox(width: 10),
                Text(
                  'Coupons and offers',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: WebColors.text,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (controller.isLoadingCoupons.value && coupons.isEmpty)
              const WebSkeleton(height: 52, radius: 10)
            else if (coupons.isEmpty)
              const Text(
                'No coupons available for this order.',
                style: TextStyle(fontSize: 13, color: WebColors.muted),
              )
            else
              for (final coupon in coupons)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: WebColors.page,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: selectedCode == coupon['code'] && applied
                            ? WebColors.success
                            : WebColors.line,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    (coupon['code'] ?? '').toString(),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: WebColors.text,
                                      letterSpacing: 0.4,
                                    ),
                                  ),
                                  if (coupon['recommended'] == true) ...[
                                    const SizedBox(width: 8),
                                    const WebTag(
                                      label: 'Best',
                                      color: WebColors.navy,
                                      background: WebColors.amberSoft,
                                    ),
                                  ],
                                ],
                              ),
                              if ((coupon['description'] ?? '')
                                  .toString()
                                  .isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  coupon['description'].toString(),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: WebColors.muted,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 3),
                              Text(
                                coupon['eligible'] == true
                                    ? 'Save ${formatMoney((coupon['estimatedDiscount'] as num?)?.toInt() ?? 0)}'
                                    : 'Not eligible: ${coupon['ineligibleReason'] ?? 'Conditions not met'}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: coupon['eligible'] == true
                                      ? WebColors.success
                                      : WebColors.danger,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 12),
                        if (applied && selectedCode == coupon['code'])
                          OutlinedButton(
                            onPressed: controller.removeCoupon,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: WebColors.danger,
                              side: const BorderSide(color: WebColors.danger),
                            ),
                            child: const Text('Remove'),
                          )
                        else
                          OutlinedButton(
                            onPressed: coupon['eligible'] == true
                                ? () => controller.applyCoupon(
                                      overrideCode:
                                          coupon['code']?.toString(),
                                    )
                                : null,
                            style: OutlinedButton.styleFrom(
                              foregroundColor: WebColors.indigo,
                              side: const BorderSide(color: WebColors.indigo),
                            ),
                            child: const Text('Apply'),
                          ),
                      ],
                    ),
                  ),
                ),
            if (controller.couponError.value.isNotEmpty)
              Text(
                controller.couponError.value,
                style: const TextStyle(fontSize: 12.5, color: WebColors.danger),
              ),
          ],
        );
      }),
    );
  }
}

class _OrderSummary extends StatelessWidget {
  const _OrderSummary({required this.controller, required this.cart});

  final CheckoutController controller;
  final CartController cart;

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final items = cart.cart.value?.items ?? [];
      final cartTotal = controller.cartTotal;
      final couponPaise = (controller.couponDiscount.value * 100).round();
      final shipping = controller.shippingCharge.round();
      final finalTotal = controller.finalTotal.round();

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
            const SizedBox(height: 12),
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        width: 46,
                        height: 46,
                        child: (item.product?.mainImage ?? '').isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: item.product!.mainImage,
                                fit: BoxFit.cover,
                                memCacheWidth: 120,
                              )
                            : const ColoredBox(
                                color: Color(0xFFF1F5F9),
                                child: Icon(
                                  Icons.image_outlined,
                                  size: 18,
                                  color: WebColors.muted,
                                ),
                              ),
                      ),
                    ),
                    const SizedBox(width: 10),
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
                              fontWeight: FontWeight.w700,
                              color: WebColors.text,
                            ),
                          ),
                          Text(
                            'Qty ${item.quantity}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: WebColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatMoney(item.subtotal),
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: WebColors.text,
                      ),
                    ),
                  ],
                ),
              ),
            const Divider(height: 20),
            _SummaryRow(label: 'Items total', value: formatMoney(cartTotal)),
            if (couponPaise > 0)
              _SummaryRow(
                label: 'Coupon discount',
                value: '- ${formatMoney(couponPaise)}',
                valueColor: WebColors.success,
              ),
            _SummaryRow(
              label: 'Delivery charges',
              value: shipping == 0 ? 'Free' : formatMoney(shipping),
              valueColor: shipping == 0 ? WebColors.success : WebColors.text,
            ),
            const Divider(height: 20),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Total payable',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: WebColors.text,
                    ),
                  ),
                ),
                Text(
                  formatMoney(finalTotal),
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: WebColors.text,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: controller.isProcessing.value
                    ? null
                    : () => controller.placeOrder(),
                style: FilledButton.styleFrom(
                  backgroundColor: WebColors.amber,
                  foregroundColor: WebColors.navy,
                  disabledBackgroundColor: const Color(0xFFE2E8F0),
                  textStyle: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                child: Text(
                  controller.isProcessing.value
                      ? 'Processing order...'
                      : 'Place order',
                ),
              ),
            ),
            const SizedBox(height: 10),
            const Text(
              'By placing the order you agree to the store terms. Payment is verified by the server.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: WebColors.muted),
            ),
            TextButton(
              onPressed: () => Get.toNamed(AppRoutes.cart),
              child: const Text(
                'Back to cart',
                style: TextStyle(fontSize: 12.5),
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor = WebColors.text,
  });

  final String label;
  final String value;
  final Color valueColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 13, color: WebColors.muted),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
