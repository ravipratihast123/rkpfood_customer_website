import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';
import '../core/utils/safe_snackbar.dart';

class ConnectivityService extends GetxService {
  final _connectivity = Connectivity();
  final RxBool isConnected = true.obs;

  @override
  void onInit() {
    super.onInit();
    _connectivity.onConnectivityChanged.listen((event) {
      _handleConnectivity(event);
    });
    _checkInitialConnection();
  }

  Future<void> _checkInitialConnection() async {
    try {
      final result = await _connectivity.checkConnectivity();
      _handleConnectivity(result);
    } catch (_) {}
  }

  void _handleConnectivity(dynamic result) {
    bool connected = true;
    if (result is List<ConnectivityResult>) {
      connected = !result.contains(ConnectivityResult.none);
    } else if (result is ConnectivityResult) {
      connected = result != ConnectivityResult.none;
    }

    final bool statusChanged = isConnected.value != connected;
    isConnected.value = connected;

    if (!connected && statusChanged) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        showSafeSnackbar('No Internet', 'Please check your connection');
      });
    }
  }
}
