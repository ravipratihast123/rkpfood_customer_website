import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../routes/app_routes.dart';
import '../../theme/app_colors.dart';
import '../../widgets/programmatic_lottie.dart';
import 'wallet_controller.dart';

class WalletView extends GetView<WalletController> {
  const WalletView({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Wallet'),
        actions: [
          IconButton(
            onPressed: controller.refreshAll,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: Obx(() {
        if (controller.isLoading.value && controller.transactions.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const ProgrammaticLottie(
                  kind: ProgrammaticLottieKind.pulseLoader,
                  size: 72,
                ),
                const SizedBox(height: 12),
                Text(
                  'Loading wallet...',
                  style: TextStyle(color: palette.textSecondary),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.refreshAll,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _balanceCard(),
                  const SizedBox(height: 14),
                  _scratchWinBanner(context, palette),
                  const SizedBox(height: 20),
                  Text(
                    'Quick Top-Up',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  _actions(palette),
                  const SizedBox(height: 20),
                  _stats(context, palette),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Text(
                        'Transaction Ledger',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Spacer(),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _filterChips(),
                  const SizedBox(height: 12),
                  if (controller.transactions.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(28),
                        child: Column(
                          children: [
                            Icon(
                              Icons.account_balance_wallet_outlined,
                              size: 40,
                              color: palette.textHint,
                            ),
                            const SizedBox(height: 10),
                            Text(
                              'No wallet transactions yet',
                              style: TextStyle(
                                color: palette.textSecondary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    ...controller.transactions
                        .map((tx) => _txTile(context, palette, tx)),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _balanceCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppColors.softShadow(Brightness.light),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Main Wallet Balance',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.shield_outlined, color: Colors.white, size: 14),
                    SizedBox(width: 4),
                    Text(
                      'Verified',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Obx(
            () => Text(
              controller.formatRupees(controller.mainBalancePaise.value),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Promotional Cashback',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Obx(
                    () => Text(
                      controller.formatRupees(controller.promoBalancePaise.value),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'Total Available',
                    style: TextStyle(color: Colors.white70, fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Obx(
                    () => Text(
                      controller.formatRupees(
                        controller.mainBalancePaise.value +
                            controller.promoBalancePaise.value,
                      ),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actions(AppPalette palette) {
    final amounts = [100, 200, 500, 1000, 2000, 5000];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ...amounts.map(
          (a) => ActionChip(
            avatar: const Icon(Icons.add_circle_outline, size: 16, color: AppColors.primary),
            label: Text('+₹$a'),
            onPressed: () => controller.addMoney(a),
          ),
        ),
        ActionChip(
          backgroundColor: palette.primarySoft,
          avatar: const Icon(Icons.edit_outlined, size: 16, color: AppColors.primary),
          label: const Text('Custom'),
          onPressed: _customAmount,
        ),
      ],
    );
  }

  void _customAmount() {
    final c = TextEditingController();
    Get.dialog(
      AlertDialog(
        title: const Text('Add Money to Wallet'),
        content: TextField(
          controller: c,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            labelText: 'Amount (₹)',
            prefixText: '₹ ',
          ),
        ),
        actions: [
          TextButton(onPressed: Get.back, child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              final v = int.tryParse(c.text.trim());
              if (v != null && v > 0) {
                Get.back();
                controller.addMoney(v);
              }
            },
            child: const Text('Proceed to Pay'),
          ),
        ],
      ),
    );
  }

  Widget _scratchWinBanner(BuildContext context, AppPalette palette) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: palette.primarySoft,
          child: const Icon(Icons.auto_awesome_rounded, color: AppColors.primary),
        ),
        title: const Text('Scratch & Win Rewards',
            style: TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Obx(() => Text(
              controller.unscratchedCardsCount.value > 0
                  ? '${controller.unscratchedCardsCount.value} card(s) ready to scratch • Pending: ${controller.formatRupees(controller.pendingCashbackPaise.value)}'
                  : 'Pending cashback: ${controller.formatRupees(controller.pendingCashbackPaise.value)}',
              style: TextStyle(fontSize: 12, color: palette.textSecondary),
            )),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () async {
          await Get.toNamed(AppRoutes.scratchCards);
          controller.refreshAll();
        },
      ),
    );
  }

  Widget _filterChips() {
    const filters = [
      ('all', 'All'),
      ('main', 'Main Wallet'),
      ('promotional', 'Promotional'),
      ('cashback', 'Cashback'),
    ];
    return Obx(
      () => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: filters.map((item) {
          final selected = controller.ledgerFilter.value == item.$1;
          return ChoiceChip(
            label: Text(item.$2),
            selected: selected,
            onSelected: (_) => controller.setLedgerFilter(item.$1),
          );
        }).toList(),
      ),
    );
  }

  Widget _stats(BuildContext context, AppPalette palette) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Wallet & Cashback Summary',
                style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 12),
            _statRow(palette, 'Main Added', controller.totalAddedPaise),
            const Divider(height: 16),
            _statRow(palette, 'Total Spent', controller.totalSpentPaise),
            const Divider(height: 16),
            _statRow(palette, 'Pending Cashback', controller.pendingCashbackPaise),
            const Divider(height: 16),
            _statRow(palette, 'Credited Cashback', controller.totalCashbackPaise),
            const Divider(height: 16),
            _statRow(palette, 'Expiring Soon (14d)', controller.expiringCashbackPaise),
            const Divider(height: 16),
            _statRow(palette, 'Expired Cashback', controller.expiredCashbackPaise),
            const Divider(height: 16),
            _statRow(palette, 'Reversed Cashback', controller.reversedCashbackPaise),
            const Divider(height: 16),
            _statRow(palette, 'Coupon Savings', controller.couponSavingsPaise),
            const Divider(height: 16),
            _statRow(palette, 'Refunds Received', controller.totalRefundPaise),
          ],
        ),
      ),
    );
  }

  Widget _statRow(AppPalette palette, String label, RxInt value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: TextStyle(color: palette.textSecondary)),
        Obx(
          () => Text(
            controller.formatRupees(value.value),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );
  }

  Widget _txTile(BuildContext context, AppPalette palette, Map<String, dynamic> tx) {
    final credit = tx['direction'] == 'credit';
    final amount = (tx['amountPaise'] ?? 0) as int;
    final tint = credit ? AppColors.success : AppColors.error;
    final walletType = (tx['walletType'] ?? 'main').toString().toUpperCase();
    final txStatus = (tx['status'] ?? 'completed').toString().toUpperCase();
    final txId = (tx['_id'] ?? tx['id'] ?? '').toString();
    final ref = tx['referenceType'] != null
        ? ' • ${tx['referenceType']}'
        : '';

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: tint.withValues(alpha: 0.12),
            child: Icon(
              credit ? Icons.arrow_downward_rounded : Icons.arrow_upward_rounded,
              color: tint,
              size: 20,
            ),
          ),
          title: Text(
            tx['description']?.toString() ?? tx['type']?.toString() ?? 'Transaction',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 3),
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  Text('$walletType • $txStatus$ref',
                      style: TextStyle(color: palette.textSecondary, fontSize: 11.5)),
                  if (txId.length >= 6)
                    Text('#${txId.substring(txId.length - 6)}',
                        style: TextStyle(color: palette.textHint, fontSize: 11)),
                ],
              ),
              if (tx['createdAt'] != null)
                Text(
                  tx['createdAt'].toString().substring(0, 10),
                  style: TextStyle(color: palette.textHint, fontSize: 11),
                ),
            ],
          ),
          trailing: Text(
            '${credit ? '+' : '-'}${controller.formatRupees(amount)}',
            style: TextStyle(
              color: tint,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}
