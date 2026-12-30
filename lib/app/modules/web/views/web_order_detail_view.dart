import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/formatters.dart';
import '../../../data/models/order_model.dart';
import '../../orders/orders_controller.dart';
import '../widgets/web_auth_gate.dart';
import '../widgets/web_shell.dart';
import '../widgets/web_theme.dart';

/// Website order details page for /order-details/:id.
class WebOrderDetailView extends StatefulWidget {
  const WebOrderDetailView({super.key});

  @override
  State<WebOrderDetailView> createState() => _WebOrderDetailViewState();
}

class _WebOrderDetailViewState extends State<WebOrderDetailView> {
  late final OrdersController controller;
  String? _orderId;

  @override
  void initState() {
    super.initState();
    controller = Get.find<OrdersController>();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = Get.arguments;
    final argId = args is Map ? args['id'] : null;
    final id = (argId?.toString().isNotEmpty == true)
        ? argId.toString()
        : Get.parameters['id'];
    if (id == null || id.isEmpty) return;
    if (_orderId != id) {
      _orderId = id;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) controller.loadOrderDetail(id);
      });
    }
  }

  Future<void> _confirmCancel(OrderModel order) async {
    final id = order.id;
    if (id == null || id.isEmpty) return;
    final confirmed = await Get.dialog<bool>(
      AlertDialog(
        title: const Text('Cancel order?'),
        content: const Text(
          'This cancels the order. Refunds for prepaid orders go back to the original payment method.',
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back(result: false),
            child: const Text('Keep order'),
          ),
          FilledButton(
            onPressed: () => Get.back(result: true),
            style: FilledButton.styleFrom(
              backgroundColor: WebColors.danger,
              foregroundColor: Colors.white,
            ),
            child: const Text('Cancel order'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await controller.cancelOrder(id, reason: 'Cancelled from website');
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('dd MMM yyyy, hh:mm a');
    return WebShell(
      child: WebAuthGate(
        child: WebContainer(
          child: Obx(() {
            if (controller.isLoadingDetail.value &&
                controller.orderDetail.value == null) {
              return const Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  WebSkeleton(height: 26, width: 240),
                  SizedBox(height: 16),
                  WebSkeleton(height: 90, radius: 14),
                  SizedBox(height: 16),
                  WebSkeleton(height: 260, radius: 14),
                ],
              );
            }
            final order = controller.orderDetail.value;
            if (order == null) {
              return WebEmptyState(
                icon: Icons.error_outline_rounded,
                title: 'Order not found',
                subtitle:
                    'We could not load this order. Open My Orders to try again.',
                actionLabel: 'My orders',
                onAction: () => Get.offNamed('/orders'),
              );
            }
            final statusColor = controller.getStatusColor(order.status);
            final statusLabel = controller.getStatusLabel(order.status);
            final canCancel =
                order.status == 'pending' || order.status == 'confirmed';

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Back to orders',
                      onPressed: () => Get.offNamed('/orders'),
                      icon: const Icon(Icons.arrow_back_rounded),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Order #${order.orderId ?? order.id ?? ''}',
                            style: const TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: WebColors.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            order.createdAt != null
                                ? 'Placed on ${dateFormat.format(order.createdAt!.toLocal())}'
                                : '',
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: WebColors.muted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    WebTag(
                      label: statusLabel,
                      color: statusColor,
                      background: statusColor.withValues(alpha: 0.12),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                WebPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Order progress',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: WebColors.text,
                        ),
                      ),
                      const SizedBox(height: 14),
                      _StatusStepper(order: order),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final stacked = constraints.maxWidth < 900;
                    final items = WebPanel(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Items (${order.items.length})',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: WebColors.text,
                            ),
                          ),
                          const SizedBox(height: 10),
                          for (final item in order.items)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 8),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: SizedBox(
                                      width: 56,
                                      height: 56,
                                      child: (item.productImage ?? '').isNotEmpty
                                          ? CachedNetworkImage(
                                              imageUrl: item.productImage!,
                                              fit: BoxFit.cover,
                                              memCacheWidth: 140,
                                              errorWidget: (_, __, ___) =>
                                                  const ColoredBox(
                                                color: Color(0xFFF1F5F9),
                                              ),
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
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.productName ?? 'Product',
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            fontSize: 13.5,
                                            fontWeight: FontWeight.w700,
                                            color: WebColors.text,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Qty ${item.quantity} × ${formatMoney(item.price)}',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: WebColors.muted,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    formatMoney(item.subtotal),
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: WebColors.text,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          const Divider(height: 20),
                          _AmountRow(
                            label: 'Subtotal',
                            value: formatMoney(order.subtotal),
                          ),
                          if (order.discountAmount > 0)
                            _AmountRow(
                              label: 'Discount${order.couponCode != null ? ' (${order.couponCode})' : ''}',
                              value: '- ${formatMoney(order.discountAmount)}',
                              color: WebColors.success,
                            ),
                          _AmountRow(
                            label: 'Delivery',
                            value: order.shippingCharge == 0
                                ? 'Free'
                                : formatMoney(order.shippingCharge),
                          ),
                          if (order.taxAmount > 0)
                            _AmountRow(
                              label: 'Tax',
                              value: formatMoney(order.taxAmount),
                            ),
                          const Divider(height: 20),
                          Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'Total',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                    color: WebColors.text,
                                  ),
                                ),
                              ),
                              Text(
                                formatMoney(order.totalAmount),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                  color: WebColors.text,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                    final side = Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        WebPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Shipping address',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: WebColors.text,
                                ),
                              ),
                              const SizedBox(height: 10),
                              if (order.shippingAddress == null)
                                const Text(
                                  'Address not available',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: WebColors.muted,
                                  ),
                                )
                              else ...[
                                Text(
                                  order.shippingAddress!.fullName ?? 'Customer',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: WebColors.text,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  order.shippingAddress!.fullAddress,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: WebColors.muted,
                                    height: 1.45,
                                  ),
                                ),
                                if ((order.shippingAddress!.phone ?? '')
                                    .isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    order.shippingAddress!.phone!,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                      color: WebColors.text,
                                    ),
                                  ),
                                ],
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 14),
                        WebPanel(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Payment',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  color: WebColors.text,
                                ),
                              ),
                              const SizedBox(height: 10),
                              _AmountRow(
                                label: 'Method',
                                value: _paymentLabel(order.paymentMethod),
                              ),
                              _AmountRow(
                                label: 'Status',
                                value: order.paymentStatus
                                    .replaceAll('_', ' ')
                                    .toUpperCase(),
                              ),
                            ],
                          ),
                        ),
                        if (canCancel) ...[
                          const SizedBox(height: 14),
                          SizedBox(
                            height: 44,
                            child: OutlinedButton.icon(
                              onPressed: () => _confirmCancel(order),
                              icon: const Icon(
                                Icons.cancel_outlined,
                                size: 18,
                                color: WebColors.danger,
                              ),
                              label: const Text(
                                'Cancel order',
                                style: TextStyle(color: WebColors.danger),
                              ),
                              style: OutlinedButton.styleFrom(
                                side: const BorderSide(color: WebColors.danger),
                              ),
                            ),
                          ),
                        ],
                      ],
                    );
                    if (stacked) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [items, const SizedBox(height: 16), side],
                      );
                    }
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 7, child: items),
                        const SizedBox(width: 18),
                        Expanded(flex: 4, child: side),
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

  String _paymentLabel(String method) {
    switch (method.toLowerCase()) {
      case 'razorpay':
        return 'Online payment (Razorpay)';
      case 'wallet':
        return 'Wallet';
      case 'cod':
        return 'Cash on delivery';
      default:
        return method;
    }
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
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
              color: color ?? WebColors.text,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusStepper extends StatelessWidget {
  const _StatusStepper({required this.order});

  final OrderModel order;

  static const _steps = <(String, String)>[
    ('pending', 'Placed'),
    ('confirmed', 'Confirmed'),
    ('processing', 'Processing'),
    ('packed', 'Packed'),
    ('shipped', 'Shipped'),
    ('out_for_delivery', 'Out for delivery'),
    ('delivered', 'Delivered'),
  ];

  int get _currentIndex {
    if (order.status == 'cancelled' ||
        order.status == 'return_requested' ||
        order.status == 'returned' ||
        order.status == 'refunded') {
      return -1;
    }
    final index = _steps.indexWhere((s) => s.$1 == order.status);
    return index < 0 ? 0 : index;
  }

  @override
  Widget build(BuildContext context) {
    final cancelled = _currentIndex == -1;
    if (cancelled) {
      return Text(
        'This order is ${order.status.replaceAll('_', ' ')}.',
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: WebColors.danger,
        ),
      );
    }
    final current = _currentIndex;
    return Row(
      children: List.generate(_steps.length, (i) {
        final done = i <= current;
        return Expanded(
          child: Column(
            children: [
              Row(
                children: [
                  if (i > 0)
                    Expanded(
                      child: Container(
                        height: 3,
                        color: done ? WebColors.success : WebColors.line,
                      ),
                    ),
                  Container(
                    width: 18,
                    height: 18,
                    decoration: BoxDecoration(
                      color: done ? WebColors.success : WebColors.line,
                      shape: BoxShape.circle,
                    ),
                    child: done
                        ? const Icon(
                            Icons.check_rounded,
                            size: 12,
                            color: Colors.white,
                          )
                        : null,
                  ),
                  if (i < _steps.length - 1)
                    Expanded(
                      child: Container(
                        height: 3,
                        color: i < current ? WebColors.success : WebColors.line,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                _steps[i].$2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: done ? FontWeight.w700 : FontWeight.w500,
                  color: done ? WebColors.text : WebColors.muted,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
