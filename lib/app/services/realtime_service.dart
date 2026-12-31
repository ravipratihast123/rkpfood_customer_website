import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../core/constants/api_constants.dart';
import '../core/utils/safe_snackbar.dart';
import 'api_client.dart' show ApiHost;
import 'connectivity_service.dart';
import 'secure_storage_service.dart';
import 'tts_service.dart';

/// Listens to the backend's public catalogue stream so product listings stay in
/// sync while the app is running.
///
/// The service never applies product data coming from an event. Events only
/// bump [catalogRevision]; controllers react by re-fetching from the REST API,
/// so what is rendered always comes from verified server data.
class RealtimeService extends GetxService with WidgetsBindingObserver {
  static const List<String> catalogEvents = <String>[
    'product:created',
    'product:updated',
    'product:approved',
    'product:rejected',
    'product:deleted',
    'product:stock_updated',
  ];

  /// Banner changes are separate from the product catalogue so the home
  /// screen refreshes only its banners when the admin updates them.
  static const List<String> bannerEvents = <String>[ 'banner:changed' ];

  static const List<String> rewardEvents = <String>[
    'wallet:updated',
    'cashback:credited',
    'scratch:issued',
    'scratch:unlocked',
  ];

  /// Order status updates for live order tracking.
  static const List<String> orderEvents = <String>[
    'order_update',
    'order_confirmed',
    'delivery_assigned',
    'delivery_accepted',
    'delivery_picked_up',
    'delivery_out_for_delivery',
    'delivery_arrived',
    'delivery_completed',
    'delivery_failed',
    'cod_qr_created',
    'cod_payment_success',
    'cod_qr_expired',
  ];

  io.Socket? _socket;
  Worker? _connectivityWorker;
  Timer? _reconnectTimer;

  /// Set when the app already announced a cashback credit locally (e.g. on
  /// scratch reveal) so the socket event does not speak the same message twice.
  static DateTime? _localCashbackAnnouncedAt;

  static void markLocalCashbackAnnouncement() {
    _localCashbackAnnouncedAt = DateTime.now();
  }

  static bool _recentlyAnnouncedLocally() {
    final last = _localCashbackAnnouncedAt;
    return last != null &&
        DateTime.now().difference(last) < const Duration(seconds: 5);
  }

  final RxBool isConnected = false.obs;
  final RxInt catalogRevision = 0.obs;
  final RxInt bannerRevision = 0.obs;
  final RxInt rewardRevision = 0.obs;
  final RxInt orderRevision = 0.obs;
  final Rx<Map<String, dynamic>> lastOrderPayload =
      Rx<Map<String, dynamic>>(<String, dynamic>{});
  final RxString lastEvent = ''.obs;
  final RxString lastError = ''.obs;

  /// Live delivery tracking events (authorized order rooms only).
  final Rx<Map<String, dynamic>> trackingSnapshot =
      Rx<Map<String, dynamic>>(<String, dynamic>{});
  final Rx<Map<String, dynamic>> trackingLocationUpdate =
      Rx<Map<String, dynamic>>(<String, dynamic>{});
  final Rx<Map<String, dynamic>> trackingStatusUpdate =
      Rx<Map<String, dynamic>>(<String, dynamic>{});
  final Rx<Map<String, dynamic>> trackingStopped =
      Rx<Map<String, dynamic>>(<String, dynamic>{});
  String? _trackingOrderId;
  bool _useLoopbackFallback = false;

  String get _url {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return ApiConstants.webSocketUrl;
    }
    return ApiConstants.socketUrl;
  }

  Future<RealtimeService> init() async {
    WidgetsBinding.instance.addObserver(this);
    _observeConnectivity();
    await connect();
    return this;
  }

  void _observeConnectivity() {
    if (!Get.isRegistered<ConnectivityService>()) return;
    final connectivity = Get.find<ConnectivityService>();
    _connectivityWorker = ever<bool>(connectivity.isConnected, (connected) {
      if (connected) {
        connect();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && !isConnected.value) {
      connect();
    }
  }

  Future<void> connect() async {
    if (_socket?.connected == true) return;

    _reconnectTimer?.cancel();
    _disposeSocket();

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final base = await ApiHost.resolve();
      _useLoopbackFallback = base.contains('127.0.0.1');
    }

    String? token;
    try {
      if (Get.isRegistered<SecureStorageService>()) {
        token = await Get.find<SecureStorageService>().getAccessToken();
      }
    } catch (e) {
      debugPrint('RealtimeService: token lookup failed: $e');
    }

    final socket = io.io(
      _url,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableReconnection()
          .setReconnectionDelay(2000)
          .setReconnectionAttempts(1000)
          .setAuth({'token': token ?? ''})
          .build(),
    );

    socket.onConnect((_) {
      if (!identical(_socket, socket)) return;
      isConnected.value = true;
      debugPrint('RealtimeService: connected to $_url');
      // Rooms are lost after a reconnect; re-subscribe to the open tracking screen.
      final trackingOrderId = _trackingOrderId;
      if (trackingOrderId != null && trackingOrderId.isNotEmpty) {
        socket.emit('delivery:location:subscribe', {'orderId': trackingOrderId});
      }
    });

    socket.onDisconnect((reason) {
      if (!identical(_socket, socket)) return;
      isConnected.value = false;
      debugPrint('RealtimeService: disconnected ($reason)');
    });

    socket.onConnectError((error) {
      if (!identical(_socket, socket)) return;
      isConnected.value = false;
      final errStr = error.toString();
      lastError.value = errStr;
      debugPrint('RealtimeService: connect error: $errStr');
      if (!kIsWeb &&
          defaultTargetPlatform == TargetPlatform.android &&
          !_useLoopbackFallback &&
          errStr.contains('10.0.2.2') &&
          errStr.contains('Network is unreachable')) {
        _useLoopbackFallback = false;
        Future<void>.delayed(const Duration(milliseconds: 250), connect);
      }
    });

    for (final event in catalogEvents) {
      socket.on(event, (data) {
        // Only a signal: controllers re-fetch verified data from the API.
        lastEvent.value = event;
        catalogRevision.value++;
        debugPrint('RealtimeService: $event -> catalogue refresh scheduled');
      });
    }

    for (final event in bannerEvents) {
      socket.on(event, (data) {
        // Only a signal: the controller re-fetches banners from the API.
        lastEvent.value = event;
        bannerRevision.value++;
        debugPrint('RealtimeService: $event -> banner refresh scheduled');
      });
    }

    for (final event in rewardEvents) {
      socket.on(event, (data) {
        lastEvent.value = event;
        rewardRevision.value++;
        if (event == 'cashback:credited' && data is Map) {
          final amt = (data['amountPaise'] as num?)?.toInt() ?? 0;
          if (amt > 0 && !_recentlyAnnouncedLocally()) {
            final rupees = (amt / 100).toStringAsFixed(0);
            _announce(
              '$rupees रुपये का कैशबैक आपके मेन वॉलेट में क्रेडिट हो गया है।',
              hinglishText:
                  '$rupees rupaye ka cashback aapke Main Wallet me credit ho gaya hai.',
            );
          }
        }
        debugPrint('RealtimeService: $event -> wallet & scratch refresh scheduled');
      });
    }

    for (final event in orderEvents) {
      socket.on(event, (data) {
        lastEvent.value = event;
        orderRevision.value++;
        if (data is Map) {
          lastOrderPayload.value = Map<String, dynamic>.from(data);
        }
        debugPrint('RealtimeService: $event -> order refresh scheduled');
      });
    }

    socket.on('delivery:location:snapshot', (data) {
      if (data is Map) {
        trackingSnapshot.value = Map<String, dynamic>.from(data);
      }
    });
    socket.on('delivery:location:updated', (data) {
      if (data is Map) {
        trackingLocationUpdate.value = Map<String, dynamic>.from(data);
      }
    });
    socket.on('delivery:status:updated', (data) {
      if (data is Map) {
        trackingStatusUpdate.value = Map<String, dynamic>.from(data);
      }
    });
    socket.on('delivery:location:stopped', (data) {
      if (data is Map) {
        trackingStopped.value = Map<String, dynamic>.from(data);
      }
    });

    _socket = socket;
    socket.connect();
  }

  /// Joins the authorized tracking room for one order. The backend checks
  /// order ownership and returns the current snapshot.
  Future<bool> subscribeTracking(String orderId) async {
    _trackingOrderId = orderId;
    if (_socket == null || _socket?.connected != true) {
      await connect();
    }
    final socket = _socket;
    if (socket == null) return false;
    for (var i = 0; i < 24 && !socket.connected; i++) {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    if (!socket.connected) return false;
    socket.emit('delivery:location:subscribe', {'orderId': orderId});
    return true;
  }

  void unsubscribeTracking(String orderId) {
    if (_trackingOrderId == orderId) _trackingOrderId = null;
    final socket = _socket;
    if (socket != null && socket.connected) {
      socket.emit('delivery:location:unsubscribe', {'orderId': orderId});
    }
  }

  Future<void> disconnect() async {
    _reconnectTimer?.cancel();
    _disposeSocket();
    isConnected.value = false;
  }

  void _disposeSocket() {
    final socket = _socket;
    _socket = null;
    if (socket == null) return;
    for (final event in catalogEvents) {
      socket.off(event);
    }
    for (final event in bannerEvents) {
      socket.off(event);
    }
    for (final event in rewardEvents) {
      socket.off(event);
    }
    for (final event in orderEvents) {
      socket.off(event);
    }
    socket.off('delivery:location:snapshot');
    socket.off('delivery:location:updated');
    socket.off('delivery:status:updated');
    socket.off('delivery:location:stopped');
    socket.off('connect');
    socket.off('disconnect');
    socket.off('connect_error');
    socket.dispose();
  }

  Future<void> _announce(String hindiText, {String? hinglishText}) async {
    final ok = await CashbackTtsService.instance
        .speakHindi(hindiText, hinglishText: hinglishText);
    if (!ok) {
      showSafeSnackbar('कैशबैक', hindiText);
    }
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivityWorker?.dispose();
    disconnect();
    super.onClose();
  }
}
