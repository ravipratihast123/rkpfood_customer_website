import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../core/constants/api_constants.dart';
import '../../core/constants/app_assets.dart';
import '../../core/utils/safe_snackbar.dart';
import '../../services/api_client.dart';
import '../../services/realtime_service.dart';
import '../../services/tts_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_lottie_widgets.dart';

class ScratchWinController extends GetxController {
  final ApiClient _api = Get.find<ApiClient>();

  final RxBool isLoading = true.obs;
  final RxBool isRevealing = false.obs;
  final RxString errorMessage = ''.obs;
  final RxList<Map<String, dynamic>> cards = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> cashbackHistory = <Map<String, dynamic>>[].obs;
  final RxInt tabIndex = 0.obs;

  Worker? _realtimeWorker;

  @override
  void onInit() {
    super.onInit();
    if (Get.isRegistered<RealtimeService>()) {
      final rt = Get.find<RealtimeService>();
      _realtimeWorker = ever<int>(rt.rewardRevision, (_) => loadAll());
    }
    loadAll();
  }

  @override
  void onClose() {
    _realtimeWorker?.dispose();
    super.onClose();
  }

  Future<void> loadAll() async {
    isLoading.value = cards.isEmpty;
    errorMessage.value = '';
    try {
      final res = await _api.get(
        ApiConstants.scratchCards,
        queryParameters: {'_': DateTime.now().millisecondsSinceEpoch},
      );
      // 304 Not Modified: data is unchanged, keep current cards.
      if (res.statusCode == 304) {
        isLoading.value = false;
        return;
      }
      final raw = res.data;
      final data = raw is Map
          ? Map<String, dynamic>.from(raw['data'] as Map? ?? {})
          : <String, dynamic>{};
      cards.assignAll(
        (data['cards'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
      );
      cashbackHistory.assignAll(
        (data['cashbackHistory'] as List? ?? [])
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList(),
      );
    } catch (_) {
      errorMessage.value = 'Could not load your scratch cards right now.';
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> testAnnouncements() async {
    await CashbackTtsService.instance.speakHindi(
      'आपने 50 रुपये कैशबैक जीता! 50 रुपये का कैशबैक आपके मेन वॉलेट में क्रेडिट हो गया है।',
      hinglishText:
          'Aapne 50 rupaye cashback jeeta! 50 rupaye ka cashback aapke Main Wallet me credit ho gaya hai.',
    );
  }

  List<Map<String, dynamic>> get unscratchedCards =>
      cards.where((c) => c['status'] == 'unscratched' || c['status'] == 'ready').toList();

  List<Map<String, dynamic>> get lockedCards =>
      cards.where((c) => c['status'] == 'locked').toList();

  List<Map<String, dynamic>> get historyCards => cards
      .where((c) =>
          c['status'] == 'scratched' ||
          c['status'] == 'expired' ||
          c['status'] == 'cancelled' ||
          c['status'] == 'completed')
      .toList();

  Future<void> persistProgress(String cardId, double progress) async {
    try {
      await _api.dio.patch(
        ApiConstants.scratchProgress(cardId),
        data: {'progress': progress.clamp(0.0, 0.99)},
      );
    } catch (_) {
      // Non-fatal background progress checkpoint
    }
  }

  Future<Map<String, dynamic>?> revealCard(String cardId) async {
    if (isRevealing.value) return null;
    isRevealing.value = true;
    try {
      final res = await _api.post(ApiConstants.scratchReveal(cardId));
      final data = Map<String, dynamic>.from(res.data['data'] as Map? ?? {});
      HapticFeedback.heavyImpact();
      await loadAll();
      return data;
    } catch (e) {
      showSafeSnackbar('Scratch Card', 'Unable to reveal card right now.');
      return null;
    } finally {
      isRevealing.value = false;
    }
  }
}

class ScratchWinBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ScratchWinController>(() => ScratchWinController());
  }
}

class ScratchWinView extends GetView<ScratchWinController> {
  const ScratchWinView({super.key});

  static final _inr =
      NumberFormat.currency(locale: 'en_IN', symbol: '₹', decimalDigits: 0);

  String _paise(dynamic v) =>
      _inr.format(((v is num ? v : num.tryParse('${v ?? 0}') ?? 0)) / 100);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scratch & Win'),
        // actions: [
        //   // IconButton(
        //   //   tooltip: 'Test Hindi announcements',
        //   //   onPressed: controller.testAnnouncements,
        //   //   icon: const Icon(Icons.volume_up_rounded),
        //   // ),
        //   // IconButton(
        //   //   onPressed: controller.loadAll,
        //   //   icon: const Icon(Icons.refresh_rounded),
        //   // ),
        // ],
      ),
      body: Obx(() {
        if (controller.isLoading.value) {
          return const AppFullScreenLoader(
            assetPath: AppAssets.appLoading,
            message: 'Loading your rewards...',
          );
        }

        if (controller.errorMessage.value.isNotEmpty && controller.cards.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const AppNetworkErrorAnimation(size: 96),
                const SizedBox(height: 12),
                Text(controller.errorMessage.value),
                const SizedBox(height: 14),
                ElevatedButton(
                  onPressed: controller.loadAll,
                  child: const Text('Retry'),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: controller.loadAll,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 820),
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _buildSummaryHeader(context, palette),
                  const SizedBox(height: 16),
                  SegmentedButton<int>(
                    segments: [
                      ButtonSegment(
                        value: 0,
                        label: Text('Scratch (${controller.unscratchedCards.length})'),
                      ),
                      ButtonSegment(
                        value: 1,
                        label: Text('Locked (${controller.lockedCards.length})'),
                      ),
                      ButtonSegment(
                        value: 2,
                        label: Text('Cashback (${controller.cashbackHistory.length})'),
                      ),
                    ],
                    selected: {controller.tabIndex.value},
                    onSelectionChanged: (s) => controller.tabIndex.value = s.first,
                  ),
                  const SizedBox(height: 16),
                  if (controller.tabIndex.value == 0)
                    _buildUnscratchedSection(context, palette)
                  else if (controller.tabIndex.value == 1)
                    _buildLockedSection(palette)
                  else
                    _buildCashbackSection(palette),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildSummaryHeader(BuildContext context, AppPalette palette) {
    final pendingTotal = controller.cashbackHistory
        .where((e) => e['status'] == 'pending' || e['status'] == 'settled')
        .fold<int>(0, (s, e) => s + ((e['amountPaise'] as num?)?.toInt() ?? 0));
    final creditedTotal = controller.cashbackHistory
        .where((e) => e['status'] == 'credited')
        .fold<int>(0, (s, e) => s + ((e['amountPaise'] as num?)?.toInt() ?? 0));

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primaryDark, AppColors.primary, AppColors.accent],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Scratch & Win Cashback',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Cashback credits to your Main Wallet after order delivery & return window completion.',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 12,
                  ),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    _miniStat('Pending', _paise(pendingTotal)),
                    _miniStat('Credited', _paise(creditedTotal)),
                    _miniStat('Ready Cards', '${controller.unscratchedCards.length}'),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const AppLottieAnimation(
            assetPath: AppAssets.actionSuccess,
            width: 68,
            height: 68,
            repeat: true,
            fallbackColor: Colors.white,
          ),
        ],
      ),
    );
  }

  Widget _miniStat(String label, String val) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
          Text(val, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13.5)),
        ],
      ),
    );
  }

  Widget _buildUnscratchedSection(BuildContext context, AppPalette palette) {
    final ready = controller.unscratchedCards;
    final past = controller.historyCards;

    if (ready.isEmpty && past.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            children: [
              const AppEmptyStateAnimation(assetPath: AppAssets.emptyOrders, size: 100),
              const SizedBox(height: 12),
              Text(
                'No cards ready to scratch right now',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 4),
              Text(
                'Check the Locked or Cashback tabs, or place a qualifying order to earn a new reward.',
                textAlign: TextAlign.center,
                style: TextStyle(color: palette.textSecondary, fontSize: 12.5),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (ready.isNotEmpty) ...[
          Text('Tap to Scratch', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: ready.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 260,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 0.92,
            ),
            itemBuilder: (_, idx) {
              final card = ready[idx];
              final progress = ((card['scratchProgress'] as num?)?.toDouble() ?? 0.0);
              final exp = card['expiresAt'] != null
                  ? DateFormat('dd MMM').format(DateTime.parse(card['expiresAt'].toString()).toLocal())
                  : '';
              return _ReadyScratchCard(
                card: card,
                index: idx,
                exp: exp,
                progress: progress.clamp(0.0, 0.99),
                onTap: () => _openScratchDialog(context, card),
              );
            },
          ),
          const SizedBox(height: 22),
        ],
        if (past.isNotEmpty) ...[
          Text('Past Scratch Cards', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          ...past.map((card) {
            final status = card['status']?.toString() ?? '';
            final won = ((card['rewardAmountPaise'] as num?)?.toInt() ?? 0) > 0;
            final campaign = card['campaign'] as Map? ?? {};
            final cb = card['cashback'] as Map?;
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor: won
                      ? AppColors.success.withValues(alpha: 0.14)
                      : palette.surfaceAlt,
                  child: Icon(
                    won ? Icons.card_giftcard_rounded : Icons.sentiment_neutral_outlined,
                    color: won ? AppColors.success : palette.textHint,
                  ),
                ),
                title: Text(
                  status == 'scratched'
                      ? (card['rewardLabel']?.toString() ?? _paise(card['rewardAmountPaise']))
                      : '${campaign['campaignName'] ?? 'Scratch Card'} (${status.toUpperCase()})',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: Text(
                  cb != null
                      ? 'Cashback status: ${(cb['status'] ?? '').toString().toUpperCase()} • Order ${card['qualifyingOrder']?['orderId'] ?? ''}'
                      : 'Code: ${card['cardCode'] ?? ''}',
                  style: TextStyle(fontSize: 12, color: palette.textSecondary),
                ),
                trailing: won
                    ? Text(
                        _paise(card['rewardAmountPaise']),
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppColors.success,
                          fontSize: 15,
                        ),
                      )
                    : null,
              ),
            );
          }),
        ],
      ],
    );
  }

  Widget _buildLockedSection(AppPalette palette) {
    final locked = controller.lockedCards;
    if (locked.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('No locked scratch cards right now.')),
        ),
      );
    }
    return Column(
      children: locked.map((card) {
        final campaign = card['campaign'] as Map? ?? {};
        final ord = card['qualifyingOrder'] as Map? ?? {};
        final cond = card['unlockCondition']?.toString() ?? 'order_paid';
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: AppColors.warning.withValues(alpha: 0.14),
              child: const Icon(Icons.lock_outline_rounded, color: AppColors.warning),
            ),
            title: Text(campaign['campaignName']?.toString() ?? 'Locked Reward'),
            subtitle: Text(
              cond == 'order_delivered'
                  ? 'Unlocks automatically after Order ${ord['orderId'] ?? ''} is delivered.'
                  : 'Unlocks once payment for Order ${ord['orderId'] ?? ''} is verified.',
              style: TextStyle(fontSize: 12, color: palette.textSecondary),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCashbackSection(AppPalette palette) {
    final list = controller.cashbackHistory;
    if (list.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('No cashback rewards yet.')),
        ),
      );
    }
    return Column(
      children: list.map((e) {
        final status = (e['status'] ?? 'pending').toString();
        final ord = e['order'] as Map? ?? {};
        final color = status == 'credited'
            ? AppColors.success
            : status == 'settled'
                ? AppColors.primary
                : status == 'reversed' || status == 'cancelled'
                    ? AppColors.error
                    : AppColors.warning;
        String detail = 'Return window: ${e['returnWindowDays'] ?? 7} days';
        if (status == 'pending' && e['eligibleAt'] != null) {
          final dt = DateTime.tryParse(e['eligibleAt'].toString())?.toLocal();
          if (dt != null) {
            detail = 'Credits after ${DateFormat('dd MMM yyyy').format(dt)} (return period)';
          }
        } else if (status == 'pending') {
          detail = 'Waiting for Order ${ord['orderId'] ?? ''} delivery';
        }
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: color.withValues(alpha: 0.12),
              child: Icon(
                status == 'credited' ? Icons.check_circle_outline : Icons.schedule_rounded,
                color: color,
              ),
            ),
            title: Text('Order ${ord['orderId'] ?? ''} • ${_paise(e['amountPaise'])}'),
            subtitle: Text('${status.toUpperCase()} • $detail',
                style: TextStyle(fontSize: 12, color: palette.textSecondary)),
            trailing: Text(
              _paise(e['amountPaise']),
              style: TextStyle(fontWeight: FontWeight.w800, color: color, fontSize: 15),
            ),
          ),
        );
      }).toList(),
    );
  }

  Future<void> _openScratchDialog(BuildContext context, Map<String, dynamic> card) async {
    await Get.dialog(
      _ScratchRevealDialog(
        card: card,
        controller: controller,
        formatPaise: _paise,
      ),
      barrierDismissible: true,
    );
  }
}

class _ScratchRevealDialog extends StatefulWidget {
  const _ScratchRevealDialog({
    required this.card,
    required this.controller,
    required this.formatPaise,
  });

  final Map<String, dynamic> card;
  final ScratchWinController controller;
  final String Function(dynamic) formatPaise;

  @override
  State<_ScratchRevealDialog> createState() => _ScratchRevealDialogState();
}

class _ScratchRevealDialogState extends State<_ScratchRevealDialog>
    with SingleTickerProviderStateMixin {
  final Set<int> _scratchedCells = <int>{};
  static const int _gridDim = 8;
  bool _revealed = false;
  bool _requestingReveal = false;
  Map<String, dynamic>? _revealedCard;
  Map<String, dynamic>? _cashbackInfo;
  Timer? _syncDebounce;
  late final AnimationController _celebrate = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1000),
  );

  @override
  void initState() {
    super.initState();
    final saved = ((widget.card['scratchProgress'] as num?)?.toDouble() ?? 0.0).clamp(0.0, 0.99);
    final preCells = (saved * _gridDim * _gridDim).round();
    for (var i = 0; i < preCells; i++) {
      _scratchedCells.add(i);
    }
  }

  Future<void> _announce(String hindiText, {String? hinglishText}) async {
    final ok = await CashbackTtsService.instance
        .speakHindi(hindiText, hinglishText: hinglishText);
    if (!ok) {
      Get.snackbar('कैशबैक', hindiText, snackPosition: SnackPosition.BOTTOM);
    }
  }

  @override
  void dispose() {
    _syncDebounce?.cancel();
    _celebrate.dispose();
    super.dispose();
  }

  double get _progress => _scratchedCells.length / (_gridDim * _gridDim);

  void _handleScratch(Offset localPos, Size size) {
    if (_revealed || _requestingReveal) return;
    final col = (localPos.dx / size.width * _gridDim).floor().clamp(0, _gridDim - 1);
    final row = (localPos.dy / size.height * _gridDim).floor().clamp(0, _gridDim - 1);

    var changed = false;
    for (var dc = -1; dc <= 1; dc++) {
      for (var dr = -1; dr <= 1; dr++) {
        final nc = (col + dc).clamp(0, _gridDim - 1);
        final nr = (row + dr).clamp(0, _gridDim - 1);
        if (math.sqrt((dc * dc + dr * dr).toDouble()) <= 1.45) {
          if (_scratchedCells.add(nr * _gridDim + nc)) changed = true;
        }
      }
    }
    if (!changed) return;

    setState(() {});
    final p = _progress;
    final cardId = widget.card['_id']?.toString() ?? '';

    if (p >= 0.48) {
      _triggerServerReveal();
    } else {
      _syncDebounce?.cancel();
      _syncDebounce = Timer(const Duration(milliseconds: 500), () {
        if (!_revealed && cardId.isNotEmpty) {
          widget.controller.persistProgress(cardId, p);
        }
      });
    }
  }

  Future<void> _triggerServerReveal() async {
    if (_requestingReveal || _revealed) return;
    setState(() => _requestingReveal = true);
    final cardId = widget.card['_id']?.toString() ?? '';
    final res = await widget.controller.revealCard(cardId);
    if (!mounted) return;
    if (res != null) {
      setState(() {
        _revealed = true;
        _requestingReveal = false;
        _revealedCard = Map<String, dynamic>.from(res['card'] as Map? ?? {});
        _cashbackInfo = res['cashback'] is Map
            ? Map<String, dynamic>.from(res['cashback'] as Map)
            : null;
      });
      final reward = (_revealedCard?['rewardAmountPaise'] as num?)?.toInt() ?? 0;
      if (reward > 0) {
        _celebrate.forward(from: 0);
        final rupees = (reward / 100).toStringAsFixed(0);
        final credited = _cashbackInfo?['status']?.toString() == 'credited';
        if (credited) {
          // Avoid duplicate Hindi speech from the socket 'cashback:credited' event.
          RealtimeService.markLocalCashbackAnnouncement();
          _announce(
            'आपने $rupees रुपये कैशबैक जीता! $rupees रुपये का कैशबैक आपके मेन वॉलेट में क्रेडिट हो गया है।',
          //   hinglishText:
          //       // 'Aapne $rupees rupaye cashback jeeta! $rupees rupaye ka cashback aapke Main Wallet me credit ho gaya hai.',
          );
        } else {
          _announce(
            'आपने $rupees रुपये कैशबैक जीता!',
            // hinglishText: 'Aapne $rupees rupaye cashback jeeta!',
          );
        }
      }
    } else {
      setState(() => _requestingReveal = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final campaign = widget.card['campaign'] as Map? ?? {};
    final amtPaise = (_revealedCard?['rewardAmountPaise'] as num?)?.toInt() ?? 0;
    final won = amtPaise > 0;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: SizedBox(
          width: 310,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                campaign['campaignName']?.toString() ?? 'Scratch & Win',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                _revealed
                    ? 'Reward determined securely by server'
                    : 'Rub across the foil (${(_progress * 100).round()}%) to unlock your reward',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: context.palette.textSecondary),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: 240,
                height: 240,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      // Under-layer reward display (only populated AFTER server reveals)
                      Container(
                        color: won
                            ? AppColors.success.withValues(alpha: 0.12)
                            : context.palette.surfaceAlt,
                        padding: const EdgeInsets.all(16),
                        child: _requestingReveal
                            ? const AppLoadingAnimation(
                                assetPath: AppAssets.appLoading,
                                size: 76,
                                message: 'Revealing reward...',
                              )
                            : _revealed
                                ? Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      AppSuccessAnimation(
                                        assetPath: won
                                            ? AppAssets.paymentSuccess
                                            : AppAssets.actionSuccess,
                                        size: 84,
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        won
                                            ? 'You won ${widget.formatPaise(amtPaise)}!'
                                            : (_revealedCard?['rewardLabel']?.toString() ?? 'No reward this time'),
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w800,
                                          color: won ? AppColors.success : context.palette.textPrimary,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        won
                                            ? (_cashbackInfo?['status'] == 'credited'
                                                ? 'Main Wallet में क्रेडिट हो गया!'
                                                : 'Pending return window (${_cashbackInfo?['returnWindowDays'] ?? 7}d) after delivery')
                                            : 'Better luck on your next order!',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: context.palette.textSecondary,
                                        ),
                                      ),
                                    ],
                                  )
                                : const Center(
                                    child: Icon(Icons.card_giftcard_rounded,
                                        size: 64, color: AppColors.primary),
                                  ),
                      ),
                      if (!_revealed && !_requestingReveal)
                        GestureDetector(
                          onPanStart: (d) => _handleScratch(d.localPosition, const Size(240, 240)),
                          onPanUpdate: (d) => _handleScratch(d.localPosition, const Size(240, 240)),
                          child: CustomPaint(
                            painter: _FoilPainter(
                              scratchedCells: _scratchedCells,
                              gridDim: _gridDim,
                            ),
                          ),
                        ),
                      if (!_revealed && !_requestingReveal)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: Center(
                              child: _ScratchHint(progress: _progress),
                            ),
                          ),
                        ),
                      if (_revealed && won)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: AnimatedBuilder(
                              animation: _celebrate,
                              builder: (_, __) => CustomPaint(
                                painter: _ConfettiPainter(progress: _celebrate.value),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: _revealed ? 1 : _progress,
                        minHeight: 6,
                        backgroundColor: context.palette.surfaceAlt,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          won ? AppColors.success : AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    '${_revealed ? 100 : (_progress * 100).round()}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: context.palette.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (!_revealed && !_requestingReveal)
                    TextButton(
                      onPressed: _triggerServerReveal,
                      child: const Text('Scratch All'),
                    ),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(88, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 22),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(_revealed ? 'Done' : 'Later'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FoilPainter extends CustomPainter {
  _FoilPainter({required this.scratchedCells, required this.gridDim});

  final Set<int> scratchedCells;
  final int gridDim;

  @override
  void paint(Canvas canvas, Size size) {
    final cw = size.width / gridDim;
    final ch = size.height / gridDim;
    final paint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFF3730A3), Color(0xFF6366F1), Color(0xFF0EA5E9)],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
    final sheen = Paint()..color = Colors.white.withValues(alpha: 0.06);

    for (var r = 0; r < gridDim; r++) {
      for (var c = 0; c < gridDim; c++) {
        if (scratchedCells.contains(r * gridDim + c)) continue;
        final rect = Rect.fromLTWH(c * cw, r * ch, cw + 0.6, ch + 0.6);
        canvas.drawRect(rect, paint);
        if ((r + c) % 3 == 0) {
          canvas.drawRect(rect, sheen);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _FoilPainter oldDelegate) =>
      oldDelegate.scratchedCells.length != scratchedCells.length;
}

class _ReadyScratchCard extends StatefulWidget {
  const _ReadyScratchCard({
    required this.card,
    required this.index,
    required this.exp,
    required this.progress,
    required this.onTap,
  });

  final Map<String, dynamic> card;
  final int index;
  final String exp;
  final double progress;
  final VoidCallback onTap;

  @override
  State<_ReadyScratchCard> createState() => _ReadyScratchCardState();
}

class _ReadyScratchCardState extends State<_ReadyScratchCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shimmer = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();
  bool _pressed = false;

  @override
  void dispose() {
    _shimmer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final campaign = widget.card['campaign'] as Map? ?? {};
    final progress = widget.progress;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 380 + (widget.index % 6) * 70),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) => Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, (1 - t) * 18),
          child: child,
        ),
      ),
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF312E81), Color(0xFF4F46E5), Color(0xFF7C3AED)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(22),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF4F46E5).withValues(alpha: 0.32),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                children: [
                  Positioned(
                    top: -26,
                    right: -20,
                    child: Container(
                      width: 92,
                      height: 92,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withValues(alpha: 0.08),
                      ),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _shimmer,
                        builder: (context, _) {
                          final shift = -1.6 + _shimmer.value * 3.2;
                          return DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment(shift, 0),
                                end: Alignment(shift + 0.8, 0),
                                colors: [
                                  Colors.white.withValues(alpha: 0),
                                  Colors.white.withValues(alpha: 0.18),
                                  Colors.white.withValues(alpha: 0),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.auto_awesome_rounded,
                                color: Colors.amber,
                                size: 18,
                              ),
                            ),
                            const Spacer(),
                            if (widget.exp.isNotEmpty)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 7, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.18),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'Exp ${widget.exp}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        Center(
                          child: Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white.withValues(alpha: 0.14),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.25),
                              ),
                            ),
                            child: const Icon(
                              Icons.touch_app_rounded,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              campaign['campaignName']?.toString() ??
                                  'Scratch & Win',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              progress > 0
                                  ? 'Resume (${(progress * 100).round()}% scratched)'
                                  : 'Scratch to reveal cashback',
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 11,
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
        ),
      ),
    );
  }
}

class _ScratchHint extends StatefulWidget {
  const _ScratchHint({required this.progress});

  final double progress;

  @override
  State<_ScratchHint> createState() => _ScratchHintState();
}

class _ScratchHintState extends State<_ScratchHint>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: (1 - widget.progress * 3).clamp(0.0, 1.0),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, child) => Transform.translate(
          offset: Offset((_ctrl.value - 0.5) * 26, 0),
          child: child,
        ),
        child: const Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.swipe_rounded, color: Colors.white, size: 34),
            SizedBox(height: 6),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xCC1E1B4B),
                borderRadius: BorderRadius.all(Radius.circular(20)),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                child: Text(
                  'SCRATCH HERE',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 11,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final center = size.center(Offset.zero);
    const colors = [
      Color(0xFFF59E0B),
      Color(0xFF10B981),
      Color(0xFF6366F1),
      Color(0xFFEC4899),
      Color(0xFF0EA5E9),
    ];
    final paint = Paint();
    final eased = Curves.easeOut.transform(progress);
    final alpha = 1 - progress;
    for (var i = 0; i < 26; i++) {
      final angle = (i / 26) * math.pi * 2 + i * 0.35;
      final speed = 60 + (i % 5) * 18;
      final dist = speed * eased;
      final dx = center.dx + math.cos(angle) * dist;
      final dy = center.dy + math.sin(angle) * dist + 40 * progress * progress;
      paint.color = colors[i % colors.length].withValues(alpha: alpha);
      final r = (i % 3 == 0 ? 4.5 : 3.0) * (1 - progress * 0.4);
      canvas.drawCircle(Offset(dx, dy), r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
