import 'dart:async';
import 'dart:math' as math;

import 'package:dio/dio.dart' show DioException;
import 'package:get/get.dart';

import '../../data/models/delivery_tracking_model.dart';
import '../../data/repositories/delivery_tracking_repository.dart';
import '../../services/realtime_service.dart';

/// Drives the live delivery tracking screen from verified backend data.
///
/// Socket.IO events only update the marker when the backend sends a real GPS
/// fix. Routes, distance and ETA come from the server (Google Directions).
class OrderTrackingController extends GetxController {
  final DeliveryTrackingRepository _repo = DeliveryTrackingRepository();

  late String orderId;

  final RxBool isLoading = true.obs;
  final RxString error = ''.obs;
  final RxString errorCode = ''.obs;
  final Rxn<DeliveryTrackingSnapshot> snapshot =
      Rxn<DeliveryTrackingSnapshot>();
  final RxString selectedSubOrderId = ''.obs;
  final Rxn<TrackingRoute> route = Rxn<TrackingRoute>();
  final RxBool isRouteLoading = false.obs;
  final RxString routeError = ''.obs;
  final RxInt clockTick = 0.obs;

  Timer? _pollTimer;
  Timer? _routeTimer;
  Timer? _clockTimer;
  Worker? _snapshotWorker;
  Worker? _locationWorker;
  Worker? _statusWorker;
  Worker? _stoppedWorker;
  Worker? _connectionWorker;
  DateTime? _lastRouteFetch;
  Duration _serverOffset = Duration.zero;
  bool _subscribing = false;

  TrackingShipment? get shipment {
    final snap = snapshot.value;
    if (snap == null || snap.shipments.isEmpty) return null;
    return snap.shipments.firstWhereOrNull(
          (s) => s.subOrderId == selectedSubOrderId.value,
        ) ??
        snap.shipments.first;
  }

  @override
  void onInit() {
    super.onInit();
    final args = Get.arguments;
    if (args is Map) {
      orderId = (args['orderId'] ?? '').toString();
      selectedSubOrderId.value = (args['subOrderId'] ?? '').toString();
    } else if (args is String) {
      orderId = args;
    }
    _registerRealtime();
    loadTracking();
    _pollTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => loadTracking(silent: true),
    );
    _routeTimer = Timer.periodic(
      const Duration(seconds: 20),
      (_) => _refreshRoute(),
    );
    _clockTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      clockTick.value++;
    });
    unawaited(_subscribeRealtime());
  }

  @override
  void onClose() {
    _pollTimer?.cancel();
    _routeTimer?.cancel();
    _clockTimer?.cancel();
    _snapshotWorker?.dispose();
    _locationWorker?.dispose();
    _statusWorker?.dispose();
    _stoppedWorker?.dispose();
    _connectionWorker?.dispose();
    if (Get.isRegistered<RealtimeService>() && orderId.isNotEmpty) {
      Get.find<RealtimeService>().unsubscribeTracking(orderId);
    }
    super.onClose();
  }

  void _registerRealtime() {
    if (!Get.isRegistered<RealtimeService>()) return;
    final rt = Get.find<RealtimeService>();

    _snapshotWorker = ever<Map<String, dynamic>>(rt.trackingSnapshot, (payload) {
      if (payload.isEmpty) return;
      final snap = DeliveryTrackingSnapshot.fromJson(payload);
      if (snap.orderId.isNotEmpty && snap.orderId != orderId) return;
      _applySnapshot(snap);
    });

    _locationWorker =
        ever<Map<String, dynamic>>(rt.trackingLocationUpdate, (payload) {
      if (payload.isEmpty) return;
      final target = shipment;
      final snap = snapshot.value;
      if (target == null || snap == null) return;
      final subId = (payload['subOrderId'] ?? '').toString();
      if (subId != target.subOrderId) return;
      final lat = _toDouble(payload['lat']);
      final lng = _toDouble(payload['lng']);
      if (lat == null || lng == null) return;
      final location = TrackingLocation(
        lat: lat,
        lng: lng,
        accuracy: _toDouble(payload['accuracy']),
        speed: _toDouble(payload['speed']),
        heading: _toDouble(payload['heading']),
        recordedAt: DateTime.tryParse('${payload['recordedAt'] ?? ''}')?.toLocal(),
        receivedAt:
            DateTime.tryParse('${payload['receivedAt'] ?? ''}')?.toLocal() ??
                DateTime.now(),
        isStale: false,
        isActive: true,
      );
      final updated = target.copyWith(
        location: location,
        deliveryStatus:
            (payload['deliveryStatus'] ?? target.deliveryStatus).toString(),
      );
      snapshot.value = snap.copyWithShipment(updated);
      _onLocationMoved(updated);
    });

    _statusWorker =
        ever<Map<String, dynamic>>(rt.trackingStatusUpdate, (payload) {
      if (payload.isEmpty) return;
      final parentId = (payload['parentOrderId'] ?? '').toString();
      if (parentId.isNotEmpty && parentId != orderId) return;
      final snap = snapshot.value;
      final subId = (payload['subOrderId'] ?? '').toString();
      final status = (payload['deliveryStatus'] ?? '').toString();
      if (snap != null && subId.isNotEmpty && status.isNotEmpty) {
        final target = snap.shipments.firstWhereOrNull(
          (s) => s.subOrderId == subId,
        );
        if (target != null) {
          final closed = ['delivered', 'failed', 'cancelled'].contains(status);
          snapshot.value = snap.copyWithShipment(
            target.copyWith(
              deliveryStatus: status,
              trackingActive: target.trackingActive && !closed,
              closed: target.closed || closed,
            ),
          );
          if (closed && selectedSubOrderId.value == subId) {
            route.value = null;
          }
        }
      }
      loadTracking(silent: true);
    });

    _stoppedWorker =
        ever<Map<String, dynamic>>(rt.trackingStopped, (payload) {
      if (payload.isEmpty) return;
      final snap = snapshot.value;
      if (snap == null) return;
      final orderRef = (payload['orderId'] ?? '').toString();
      if (orderRef.isNotEmpty &&
          orderRef != orderId &&
          orderRef != snap.orderLabel) {
        return;
      }
      loadTracking(silent: true);
    });

    _connectionWorker = ever<bool>(rt.isConnected, (connected) {
      if (connected) {
        unawaited(_subscribeRealtime());
        loadTracking(silent: true);
      }
    });
  }

  Future<void> _subscribeRealtime() async {
    if (_subscribing || !Get.isRegistered<RealtimeService>()) return;
    if (orderId.isEmpty) return;
    _subscribing = true;
    try {
      await Get.find<RealtimeService>().subscribeTracking(orderId);
    } catch (_) {
      // Socket stays optional; polling keeps the screen updated.
    } finally {
      _subscribing = false;
    }
  }

  Future<void> loadTracking({bool silent = false}) async {
    if (orderId.isEmpty) {
      errorCode.value = 'INVALID_ORDER';
      error.value = 'Order reference is missing.';
      isLoading.value = false;
      return;
    }
    if (!silent) {
      isLoading.value = true;
      error.value = '';
      errorCode.value = '';
    }
    try {
      final snap = await _repo.getTracking(orderId);
      _applySnapshot(snap);
      if (error.value.isNotEmpty) {
        error.value = '';
        errorCode.value = '';
      }
    } catch (e) {
      if (!silent || snapshot.value == null) {
        error.value = _friendlyError(e);
        errorCode.value = _errorCode(e);
      }
    } finally {
      if (!silent) isLoading.value = false;
    }
  }

  void _applySnapshot(DeliveryTrackingSnapshot snap) {
    if (snap.serverTime != null) {
      _serverOffset = snap.serverTime!.difference(DateTime.now());
    }
    snapshot.value = snap;
    if (snap.shipments.isEmpty) {
      route.value = null;
      return;
    }
    final selected = snap.shipments.firstWhereOrNull(
      (s) => s.subOrderId == selectedSubOrderId.value,
    );
    if (selected == null) {
      selectedSubOrderId.value =
          (snap.shipments.firstWhereOrNull((s) => s.trackingActive) ??
                  snap.shipments.first)
              .subOrderId;
    }
    final currentRoute = route.value;
    _refreshRoute(
      force: currentRoute == null ||
          currentRoute.subOrderId != selectedSubOrderId.value,
    );
  }

  void _onLocationMoved(TrackingShipment updated) {
    if (updated.subOrderId != selectedSubOrderId.value) return;
    final loc = updated.location;
    if (loc == null) return;
    if (!updated.trackingActive) {
      route.value = null;
      return;
    }
    final current = route.value;
    if (current == null) {
      _refreshRoute(force: true);
      return;
    }
    final moved = _distanceMeters(
      current.originLat,
      current.originLng,
      loc.lat,
      loc.lng,
    );
    final age = _lastRouteFetch == null
        ? 999
        : DateTime.now().difference(_lastRouteFetch!).inSeconds;
    if (moved >= 80 || age >= 20) {
      _refreshRoute(force: true);
    }
  }

  Future<void> _refreshRoute({bool force = false}) async {
    final target = shipment;
    if (target == null) return;
    if (!target.trackingActive || target.location == null) return;
    if (isRouteLoading.value) return;
    if (!force &&
        _lastRouteFetch != null &&
        DateTime.now().difference(_lastRouteFetch!).inSeconds < 12) {
      return;
    }
    isRouteLoading.value = true;
    try {
      final result = await _repo.getRoute(
        orderId,
        subOrderId: target.subOrderId,
      );
      if (selectedSubOrderId.value == target.subOrderId) {
        route.value = result;
        routeError.value = '';
        _lastRouteFetch = DateTime.now();
      }
    } catch (e) {
      route.value = null;
      routeError.value = _friendlyRouteError(e);
    } finally {
      isRouteLoading.value = false;
    }
  }

  /// True when the last GPS fix is older than the server's stale threshold.
  bool isLocationStale(TrackingShipment target) {
    final loc = target.location;
    if (loc == null) return false;
    final received = loc.receivedAt;
    if (received == null) return loc.isStale;
    final limit = snapshot.value?.staleAfterSec ?? 90;
    final serverNow = DateTime.now().add(_serverOffset);
    return serverNow.difference(received).inSeconds > limit;
  }

  Future<void> retry() async {
    await loadTracking();
    await _subscribeRealtime();
  }

  String _errorCode(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['code'] != null) return data['code'].toString();
      if (e.response?.statusCode == 401) return 'UNAUTHENTICATED';
      if (e.response?.statusCode == 403) return 'TRACKING_FORBIDDEN';
    }
    return '';
  }

  String _friendlyError(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      if (e.response?.statusCode == 401) {
        return 'Please sign in again to see live tracking.';
      }
      if (e.response?.statusCode == 403) {
        return 'You are not allowed to view tracking for this order.';
      }
      if (e.response?.statusCode == 404) {
        return 'Tracking information was not found for this order.';
      }
      return 'Could not load live tracking. Check your connection and try again.';
    }
    return 'Could not load live tracking. Please try again.';
  }

  String _friendlyRouteError(Object e) {
    if (e is DioException) {
      final data = e.response?.data;
      final code = data is Map ? '${data['code'] ?? ''}' : '';
      if (code == 'MAPS_NOT_CONFIGURED') {
        return 'Route and ETA need the Google Maps Directions key on the server.';
      }
      if (code == 'TRACKING_UNAVAILABLE' || code == 'TRACKING_STALE') {
        return '';
      }
      if (data is Map && data['message'] != null) {
        return data['message'].toString();
      }
      return 'Could not calculate the route now. Retrying automatically.';
    }
    return 'Could not calculate the route now. Retrying automatically.';
  }

  static double? _toDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static double _distanceMeters(
    double lat1,
    double lng1,
    double lat2,
    double lng2,
  ) {
    const earthRadius = 6371000.0;
    double toRad(double deg) => deg * math.pi / 180;
    final dLat = toRad(lat2 - lat1);
    final dLng = toRad(lng2 - lng1);
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(toRad(lat1)) *
            math.cos(toRad(lat2)) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return earthRadius * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }
}
