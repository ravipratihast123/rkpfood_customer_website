import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_assets.dart';
import '../../core/utils/safe_snackbar.dart';
import '../../data/models/delivery_tracking_model.dart';
import '../../services/realtime_service.dart';
import '../../theme/app_colors.dart';
import '../../widgets/app_lottie_widgets.dart';
import 'order_tracking_controller.dart';

class OrderTrackingView extends GetView<OrderTrackingController> {
  const OrderTrackingView({super.key});

  static bool get _interactiveMapSupported =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      backgroundColor: palette.background,
      appBar: AppBar(
        titleSpacing: 0,
        title: Obx(() {
          final label = controller.snapshot.value?.orderLabel;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Live tracking',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
              ),
              Text(
                label != null && label.isNotEmpty
                    ? 'Order #$label'
                    : 'Delivery updates',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          );
        }),
        actions: [
          Obx(() {
            final connected = Get.isRegistered<RealtimeService>()
                ? Get.find<RealtimeService>().isConnected.value
                : false;
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: _pill(
                connected ? 'Live' : 'Auto',
                connected ? AppColors.success : AppColors.textSecondary,
                icon: connected ? Icons.wifi_rounded : Icons.sync_rounded,
              ),
            );
          }),
          IconButton(
            tooltip: 'Refresh tracking',
            icon: const Icon(Icons.refresh_rounded),
            onPressed: controller.retry,
          ),
        ],
      ),
      body: Obx(() {
        // Referenced so stale warnings rebuild every few seconds.
        controller.clockTick.value;
        final snap = controller.snapshot.value;

        if (controller.isLoading.value && snap == null) {
          return const AppFullScreenLoader(
            message: 'Connecting to live delivery tracking...',
          );
        }

        if (snap == null) {
          return _errorState(context);
        }

        final shipment = controller.shipment;
        if (shipment == null) {
          return _emptyState();
        }
        return _content(context, snap, shipment);
      }),
    );
  }

  Widget _errorState(BuildContext context) {
    final code = controller.errorCode.value;
    final message = controller.error.value.isNotEmpty
        ? controller.error.value
        : 'Live tracking is not available right now.';
    final icon = code == 'TRACKING_FORBIDDEN'
        ? Icons.lock_outline_rounded
        : Icons.location_off_outlined;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const AppErrorAnimation(size: 112),
            const SizedBox(height: 14),
            const Text(
              'Tracking unavailable',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 13.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            ElevatedButton.icon(
              onPressed: controller.retry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
            const SizedBox(height: 6),
            TextButton(
              onPressed: () => Get.back(),
              child: const Text('Back to order'),
            ),
            if (icon == Icons.lock_outline_rounded)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Only the customer of this order can view its live location.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11.5, color: AppColors.textHint),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _emptyState() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppEmptyStateAnimation(size: 120),
            SizedBox(height: 12),
            Text(
              'No shipment to track',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
            SizedBox(height: 6),
            Text(
              'This order has no shipment with delivery tracking.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _content(
    BuildContext context,
    DeliveryTrackingSnapshot snap,
    TrackingShipment shipment,
  ) {
    final route = controller.route.value;
    final location = shipment.location;
    final stale = controller.isLocationStale(shipment);
    final partnerPos = location != null
        ? LatLng(location.lat, location.lng)
        : null;
    final destinationPos = route != null
        ? LatLng(route.destinationLat, route.destinationLng)
        : null;
    final polyline = route != null
        ? route
            .decodedPolyline()
            .map((p) => LatLng(p[0], p[1]))
            .toList()
        : const <LatLng>[];

    return Column(
      children: [
        if (stale || controller.error.value.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: stale
                ? _staleBanner(location)
                : _warningBanner(controller.error.value),
          ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: (partnerPos != null || destinationPos != null) &&
                            _interactiveMapSupported
                        ? _TrackingMap(
                            partner: partnerPos,
                            destination: destinationPos,
                            polyline: polyline,
                          )
                        : _MapPlaceholder(
                            shipment: shipment,
                            route: route,
                            interactive: _interactiveMapSupported,
                          ),
                  ),
                  Positioned(
                    top: 12,
                    left: 12,
                    right: 12,
                    child: _etaOverlay(shipment, route),
                  ),
                  if (stale)
                    Positioned(
                      left: 12,
                      right: 12,
                      bottom: 12,
                      child: _staleBanner(location),
                    ),
                ],
              ),
            ),
          ),
        ),
        _bottomPanel(context, snap, shipment),
      ],
    );
  }

  Widget _staleBanner(TrackingLocation? location) {
    final received = location?.receivedAt;
    final timeText =
        received != null ? DateFormat('hh:mm a').format(received.toLocal()) : null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          const Icon(Icons.gps_off_rounded, size: 18, color: Color(0xFFB45309)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              timeText != null
                  ? 'GPS updates paused. Showing the last known location from $timeText.'
                  : 'GPS updates paused. Showing the last known location.',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF92400E),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _warningBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.error.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              size: 18, color: AppColors.error),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(fontSize: 12, color: AppColors.error),
            ),
          ),
        ],
      ),
    );
  }

  Widget _etaOverlay(TrackingShipment shipment, TrackingRoute? route) {
    final trackingActive = shipment.trackingActive;
    final hasLocation = shipment.location != null;
    if (route == null && !(trackingActive && hasLocation)) {
      return const SizedBox.shrink();
    }
    const cardColor = Colors.white;
    if (route != null) {
      final minutes = math.max(1, (route.durationSeconds / 60).ceil());
      final distance = route.distanceMeters >= 1000
          ? '${(route.distanceMeters / 1000).toStringAsFixed(1)} km away'
          : '${route.distanceMeters} m away';
      return Align(
        alignment: Alignment.topLeft,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: cardColor.withValues(alpha: 0.96),
            borderRadius: BorderRadius.circular(16),
            boxShadow: AppColors.softShadow(Brightness.light),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.schedule_rounded,
                  size: 22, color: AppColors.primary),
              const SizedBox(width: 10),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Estimated delivery',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$minutes min',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        distance,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }
    // Location exists but no verified route yet.
    final error = controller.routeError.value;
    return Align(
      alignment: Alignment.topLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: cardColor.withValues(alpha: 0.96),
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppColors.softShadow(Brightness.light),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 18,
              height: 18,
              child: AppLottieAnimation(
                assetPath: AppAssets.appLoading,
                width: 18,
                height: 18,
                semanticLabel: 'Calculating route',
                fallbackIcon: Icons.route_rounded,
              ),
            ),
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 240),
              child: Text(
                error.isNotEmpty ? error : 'Calculating route and ETA...',
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _bottomPanel(
    BuildContext context,
    DeliveryTrackingSnapshot snap,
    TrackingShipment shipment,
  ) {
    final location = shipment.location;
    final route = controller.route.value;
    final partner = shipment.partner;
    final updatedText = location?.receivedAt != null
        ? DateFormat('dd MMM, hh:mm:ss a').format(location!.receivedAt!.toLocal())
        : null;
    final screenHeight = MediaQuery.of(context).size.height;
    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: screenHeight * 0.48),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          boxShadow: AppColors.softShadow(Brightness.light),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _statusHeadline(shipment),
              const SizedBox(height: 12),
              _StatusTimeline(deliveryStatus: shipment.deliveryStatus),
              const SizedBox(height: 14),
              const Divider(height: 1),
              const SizedBox(height: 14),
              _partnerRow(partner, shipment),
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.gps_fixed_rounded,
                      size: 15, color: AppColors.textSecondary),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      updatedText != null
                          ? 'Last GPS update: $updatedText'
                          : (shipment.trackingActive
                              ? 'Waiting for the first GPS update from the partner.'
                              : 'No GPS update recorded for this delivery.'),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
              if (location != null && location.accuracy != null) ...[
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(left: 21),
                  child: Text(
                    'GPS accuracy: ±${location.accuracy!.toStringAsFixed(0)} m',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
              ],
              if (route != null) ...[
                const SizedBox(height: 4),
                Padding(
                  padding: const EdgeInsets.only(left: 21),
                  child: Text(
                    'Route and ETA: Google Directions${route.fetchedAt != null ? ' • updated ${DateFormat('hh:mm:ss a').format(route.fetchedAt!.toLocal())}' : ''}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppColors.textHint,
                    ),
                  ),
                ),
              ],
              if (shipment.destination != null &&
                  shipment.destination!.fullAddress.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(Icons.location_on_outlined,
                        size: 16, color: AppColors.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        shipment.destination!.fullAddress,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusHeadline(TrackingShipment shipment) {
    final status = shipment.deliveryStatus;
    String title;
    String subtitle;
    Color color;
    switch (status) {
      case 'assigned':
        title = 'Delivery partner assigned';
        subtitle = 'Your order will start moving shortly.';
        color = AppColors.info;
        break;
      case 'accepted':
        title = 'Partner accepted your order';
        subtitle = 'The partner is heading to pick up your items.';
        color = AppColors.info;
        break;
      case 'picked_up':
        title = 'Order picked up';
        subtitle = 'Your items are with the delivery partner.';
        color = AppColors.primary;
        break;
      case 'out_for_delivery':
        title = 'Rider is on the way';
        subtitle = 'Your order is on the way to you.';
        color = AppColors.primary;
        break;
      case 'arrived':
        title = 'Delivery partner is near you';
        subtitle = 'Share the delivery OTP to complete the delivery.';
        color = AppColors.success;
        break;
      case 'delivered':
        title = 'Delivered';
        subtitle = 'This order was delivered.';
        color = AppColors.success;
        break;
      case 'failed':
        title = 'Delivery failed';
        subtitle = 'The delivery could not be completed.';
        color = AppColors.error;
        break;
      case 'cancelled':
        title = 'Order cancelled';
        subtitle = 'Live tracking is closed for this order.';
        color = AppColors.error;
        break;
      default:
        title = 'Awaiting delivery partner';
        subtitle = 'Tracking starts when a partner is assigned.';
        color = AppColors.textSecondary;
    }
    if (status != 'cancelled' &&
        ['cancelled', 'returned', 'refunded'].contains(shipment.orderStatus)) {
      title = 'Order cancelled';
      subtitle = 'Live tracking is closed for this order.';
      color = AppColors.error;
    }
    return Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(
            status == 'delivered'
                ? Icons.check_circle_rounded
                : status == 'failed' || status == 'cancelled'
                    ? Icons.error_outline_rounded
                    : Icons.delivery_dining_rounded,
            color: color,
            size: 22,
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
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _partnerRow(TrackingPartner? partner, TrackingShipment shipment) {
    if (partner == null) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.inputFill,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Row(
          children: [
            Icon(Icons.person_search_rounded, color: AppColors.textSecondary),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'No delivery partner assigned yet.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
    }
    final phone = partner.phone ?? '';
    final vehicleParts = [
      if ((partner.vehicleType ?? '').isNotEmpty) partner.vehicleType!,
      if ((partner.vehicleNumber ?? '').isNotEmpty) partner.vehicleNumber!,
    ];
    return Row(
      children: [
        CircleAvatar(
          radius: 24,
          backgroundColor: AppColors.primary.withValues(alpha: 0.12),
          backgroundImage: (partner.photoUrl != null &&
                  partner.photoUrl!.isNotEmpty)
              ? NetworkImage(partner.photoUrl!)
              : null,
          child: (partner.photoUrl == null || partner.photoUrl!.isEmpty)
              ? Text(
                  partner.name.isNotEmpty
                      ? partner.name[0].toUpperCase()
                      : 'R',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                    fontSize: 18,
                  ),
                )
              : null,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                partner.name,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                vehicleParts.isNotEmpty
                    ? vehicleParts.join(' • ')
                    : (shipment.deliveryStatus == 'assigned'
                        ? 'Delivery partner'
                        : 'Vehicle details not shared'),
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (phone.isNotEmpty)
          IconButton.filled(
            tooltip: 'Call delivery partner',
            onPressed: () => _callPartner(phone),
            style: IconButton.styleFrom(
              backgroundColor: AppColors.primary.withValues(alpha: 0.12),
              foregroundColor: AppColors.primary,
            ),
            icon: const Icon(Icons.call_rounded),
          ),
      ],
    );
  }

  Future<void> _callPartner(String phone) async {
    final cleaned = phone.replaceAll(RegExp(r'[^0-9+]'), '');
    if (cleaned.isEmpty) return;
    final uri = Uri(scheme: 'tel', path: cleaned);
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok) {
      showSafeSnackbar(
        'Call failed',
        'Could not open the dialer for $phone.',
      );
    }
  }

  Widget _pill(String label, Color color, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusTimeline extends StatelessWidget {
  const _StatusTimeline({required this.deliveryStatus});

  final String deliveryStatus;

  static const steps = <List<String>>[
    ['assigned', 'Assigned'],
    ['accepted', 'Accepted'],
    ['picked_up', 'Picked Up'],
    ['out_for_delivery', 'On The Way'],
    ['arrived', 'Near You'],
    ['delivered', 'Delivered'],
  ];

  static const icons = <IconData>[
    Icons.assignment_turned_in_rounded,
    Icons.verified_rounded,
    Icons.inventory_2_rounded,
    Icons.delivery_dining_rounded,
    Icons.location_on_rounded,
    Icons.home_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    final currentIndex = steps.indexWhere((s) => s[0] == deliveryStatus);
    final isClosedFailure =
        deliveryStatus == 'failed' || deliveryStatus == 'cancelled';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          _node(i, currentIndex, isClosedFailure),
          if (i < steps.length - 1)
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(top: 17),
                child: Container(
                  height: 3,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: i < currentIndex && !isClosedFailure
                        ? AppColors.success
                        : AppColors.divider,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _node(int index, int currentIndex, bool isClosedFailure) {
    final isCompleted = !isClosedFailure && index < currentIndex;
    final isCurrent = !isClosedFailure && index == currentIndex;
    final isDelivered = deliveryStatus == 'delivered' && index == 5;
    final color = isCompleted || isDelivered
        ? AppColors.success
        : isCurrent
            ? AppColors.primary
            : AppColors.textHint;
    final active = isCompleted || isCurrent || isDelivered;
    return SizedBox(
      width: 52,
      child: Column(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: active
                  ? color.withValues(alpha: 0.14)
                  : AppColors.inputFill,
              shape: BoxShape.circle,
              border: isCurrent ? Border.all(color: color, width: 2) : null,
            ),
            child: Icon(
              isCompleted || isDelivered
                  ? Icons.check_rounded
                  : icons[index],
              size: 18,
              color: active ? color : AppColors.textHint,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            steps[index][1],
            textAlign: TextAlign.center,
            maxLines: 2,
            style: TextStyle(
              fontSize: 10,
              fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
              color: active ? AppColors.textPrimary : AppColors.textHint,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

/// Live Google Map with a smoothly moving partner marker and the verified route.
class _TrackingMap extends StatefulWidget {
  const _TrackingMap({
    required this.partner,
    required this.destination,
    required this.polyline,
  });

  final LatLng? partner;
  final LatLng? destination;
  final List<LatLng> polyline;

  @override
  State<_TrackingMap> createState() => _TrackingMapState();
}

class _TrackingMapState extends State<_TrackingMap>
    with SingleTickerProviderStateMixin {
  GoogleMapController? _mapController;
  late final AnimationController _markerAnim;
  LatLng? _displayedPartner;
  LatLng? _animateFrom;
  LatLng? _animateTo;
  bool _fittedOnce = false;

  @override
  void initState() {
    super.initState();
    _displayedPartner = widget.partner;
    _animateTo = widget.partner;
    _markerAnim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    )..addListener(_onTick);
  }

  void _onTick() {
    final from = _animateFrom;
    final to = _animateTo;
    if (from == null || to == null) return;
    final t = Curves.easeOut.transform(_markerAnim.value);
    setState(() {
      _displayedPartner = LatLng(
        from.latitude + (to.latitude - from.latitude) * t,
        from.longitude + (to.longitude - from.longitude) * t,
      );
    });
  }

  @override
  void didUpdateWidget(covariant _TrackingMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    final incoming = widget.partner;
    if (incoming != null && incoming != oldWidget.partner) {
      _animateFrom = _displayedPartner ?? incoming;
      _animateTo = incoming;
      _markerAnim.forward(from: 0);
    }
    if (!_fittedOnce && widget.destination != null) {
      _fittedOnce = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _fitBounds());
    }
  }

  @override
  void dispose() {
    _markerAnim.removeListener(_onTick);
    _markerAnim.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _fitBounds() async {
    final controller = _mapController;
    if (controller == null) return;
    final points = <LatLng>[
      if (widget.partner != null) widget.partner!,
      if (widget.destination != null) widget.destination!,
      ...widget.polyline,
    ];
    if (points.isEmpty) return;
    if (points.length == 1) {
      await controller.animateCamera(CameraUpdate.newLatLngZoom(points.first, 15));
      return;
    }
    var minLat = points.first.latitude;
    var maxLat = points.first.latitude;
    var minLng = points.first.longitude;
    var maxLng = points.first.longitude;
    for (final p in points) {
      if (p.latitude < minLat) minLat = p.latitude;
      if (p.latitude > maxLat) maxLat = p.latitude;
      if (p.longitude < minLng) minLng = p.longitude;
      if (p.longitude > maxLng) maxLng = p.longitude;
    }
    try {
      await controller.animateCamera(
        CameraUpdate.newLatLngBounds(
          LatLngBounds(
            southwest: LatLng(minLat, minLng),
            northeast: LatLng(maxLat, maxLng),
          ),
          70,
        ),
      );
    } catch (_) {
      // Bounds can fail on very small distances; fall back to a midpoint zoom.
      await controller.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng((minLat + maxLat) / 2, (minLng + maxLng) / 2),
          15,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final destination = widget.destination;
    final partner = _displayedPartner ?? widget.partner;
    final center = partner ??
        destination ??
        const LatLng(20.5937, 78.9629); // Neutral initial camera only.

    final markers = <Marker>{
      if (destination != null)
        Marker(
          markerId: const MarkerId('destination'),
          position: destination,
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueRed,
          ),
          infoWindow: const InfoWindow(title: 'Delivery address'),
        ),
      if (partner != null)
        Marker(
          markerId: const MarkerId('delivery_partner'),
          position: partner,
          anchor: const Offset(0.5, 0.5),
          icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueGreen,
          ),
          infoWindow: const InfoWindow(title: 'Delivery partner'),
        ),
    };

    final polylines = <Polyline>{
      if (widget.polyline.length > 1)
        Polyline(
          polylineId: const PolylineId('delivery_route'),
          points: widget.polyline,
          color: AppColors.primary,
          width: 5,
          geodesic: true,
        ),
    };

    return Stack(
      children: [
        GoogleMap(
          initialCameraPosition: CameraPosition(target: center, zoom: 14),
          onMapCreated: (controller) {
            _mapController = controller;
            if (!_fittedOnce && widget.destination != null) {
              _fittedOnce = true;
              _fitBounds();
            }
          },
          markers: markers,
          polylines: polylines,
          myLocationEnabled: false,
          myLocationButtonEnabled: false,
          compassEnabled: true,
          mapToolbarEnabled: false,
          zoomControlsEnabled: false,
          padding: const EdgeInsets.only(top: 96, bottom: 24, left: 12, right: 12),
        ),
        Positioned(
          right: 12,
          bottom: 12,
          child: Material(
            color: Colors.white,
            shape: const CircleBorder(),
            elevation: 3,
            child: IconButton(
              tooltip: 'Center on delivery',
              onPressed: _fitBounds,
              icon: const Icon(Icons.my_location_rounded,
                  color: AppColors.primary),
            ),
          ),
        ),
      ],
    );
  }
}

/// Shown before the first real GPS fix (or on platforms without maps SDK).
class _MapPlaceholder extends StatelessWidget {
  const _MapPlaceholder({
    required this.shipment,
    required this.route,
    required this.interactive,
  });

  final TrackingShipment shipment;
  final TrackingRoute? route;
  final bool interactive;

  @override
  Widget build(BuildContext context) {
    final hasLocation = shipment.location != null;
    final canOpenExternal =
        hasLocation && shipment.location != null && route != null;
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFEEF2FF), Color(0xFFE0E7FF)],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppLottieAnimation(
                assetPath: hasLocation
                    ? AppAssets.orderTracking
                    : AppAssets.locationPin,
                width: 120,
                height: 120,
                repeat: true,
                semanticLabel: hasLocation
                    ? 'Delivery route'
                    : 'Waiting for live location',
                fallbackIcon: hasLocation
                    ? Icons.route_rounded
                    : Icons.location_searching_rounded,
              ),
              const SizedBox(height: 12),
              Text(
                hasLocation
                    ? 'Live map preview is not available on this device.'
                    : (shipment.trackingActive
                        ? 'Waiting for the delivery partner\'s first GPS update.'
                        : 'Live location is not active for this delivery.'),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                  color: AppColors.textPrimary,
                ),
              ),
              if (hasLocation && route != null) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: canOpenExternal ? () => _openInGoogleMaps() : null,
                  icon: const Icon(Icons.map_outlined),
                  label: const Text('Open route in Google Maps'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openInGoogleMaps() async {
    final r = route;
    if (r == null) return;
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'origin': '${r.originLat},${r.originLng}',
      'destination': '${r.destinationLat},${r.destinationLng}',
      'travelmode': 'driving',
    });
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }
}
