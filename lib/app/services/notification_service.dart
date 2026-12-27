import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';

import '../../firebase_options.dart';
import '../routes/app_routes.dart';
import 'auth_service.dart';
import 'storage_service.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {
    // Already initialized in this isolate.
  }

  final plugin = FlutterLocalNotificationsPlugin();
  const initSettings = InitializationSettings(
    android: AndroidInitializationSettings('@mipmap/ic_launcher'),
    iOS: DarwinInitializationSettings(),
  );
  try {
    await plugin.initialize(initSettings);
  } catch (_) {}

  final notification = message.notification;
  final title = notification?.title ?? message.data['title']?.toString();
  final body = notification?.body ?? message.data['body']?.toString();
  if (title == null && body == null) return;

  const details = NotificationDetails(
    android: AndroidNotificationDetails(
      'high_importance_channel',
      'High Importance Notifications',
      channelDescription: 'Important notifications for orders and payments',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
    ),
    iOS: DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  await plugin.show(
    message.hashCode,
    title,
    body,
    details,
    payload: jsonEncode(message.data),
  );
}

class NotificationService extends GetxService {
  FirebaseMessaging? get _messaging {
    try {
      return FirebaseMessaging.instance;
    } catch (_) {
      return null;
    }
  }

  final FlutterLocalNotificationsPlugin _localNotifications = FlutterLocalNotificationsPlugin();
  final StorageService _storage = Get.find<StorageService>();

  final RxInt unreadCount = 0.obs;

  Future<NotificationService> init() async {
    final messaging = _messaging;
    if (messaging == null) return this;

    try {
      final settings = await messaging.requestPermission(
        alert: true, badge: true, sound: true,
        provisional: false,
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        try {
          final token = await messaging.getToken();
          if (token != null) {
            _storage.fcmToken = token;
            if (Get.isRegistered<AuthService>()) {
              Get.find<AuthService>().updateFcmToken(token);
            }
          }
        } catch (tokenErr) {
          debugPrint('FCM getToken note: $tokenErr');
        }

        messaging.onTokenRefresh.listen((newToken) {
          _storage.fcmToken = newToken;
          if (Get.isRegistered<AuthService>()) {
            Get.find<AuthService>().updateFcmToken(newToken);
          }
        });
      }

      if (!kIsWeb) {
        const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
        const iosSettings = DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );
        const initSettings = InitializationSettings(android: androidSettings, iOS: iosSettings);
        await _localNotifications.initialize(initSettings, onDidReceiveNotificationResponse: _onNotificationTapped);

        const channel = AndroidNotificationChannel(
          'high_importance_channel', 'High Importance Notifications',
          description: 'Important notifications for orders and payments',
          importance: Importance.max,
        );
        await _localNotifications.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
            ?.createNotificationChannel(channel);

        FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
        FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);
      }
    } catch (e) {
      debugPrint('NotificationService init error: $e');
    }

    return this;
  }

  void _handleForegroundMessage(RemoteMessage message) {
    unreadCount.value++;
    if (!kIsWeb) {
      _showLocalNotification(message);
    }
  }

  void _handleNotificationTap(RemoteMessage message) {
    _navigateFromData(message.data);
  }

  void _routeFromPayload(String? payload) {
    Map<String, dynamic> data = const {};
    if (payload != null && payload.isNotEmpty) {
      try {
        final decoded = jsonDecode(payload);
        if (decoded is Map<String, dynamic>) data = decoded;
      } catch (_) {}
    }
    _navigateFromData(data);
  }

  void _navigateFromData(Map<String, dynamic> data) {
    final type = data['type']?.toString();
    switch (type) {
      case 'order':
        final id = data['orderId']?.toString();
        if (id != null && id.isNotEmpty) {
          Get.toNamed(AppRoutes.orderDetail, arguments: {'orderId': id});
          return;
        }
        break;
      case 'product':
        final id = data['productId']?.toString();
        if (id != null && id.isNotEmpty) {
          Get.toNamed(AppRoutes.productDetail,
              arguments: {'productId': id}, parameters: {'productId': id});
          return;
        }
        break;
    }
    Get.toNamed(AppRoutes.notifications);
  }

  void _onNotificationTapped(NotificationResponse response) {
    _routeFromPayload(response.payload);
  }

  Future<void> _showLocalNotification(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ?? message.data['title']?.toString();
    final body = notification?.body ?? message.data['body']?.toString();
    if (title == null && body == null) return;

    const androidDetails = AndroidNotificationDetails(
      'high_importance_channel', 'High Importance Notifications',
      importance: Importance.max,
      priority: Priority.high,
      showWhen: true,
    );
    const iosDetails = DarwinNotificationDetails(presentAlert: true, presentBadge: true, presentSound: true);
    const details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _localNotifications.show(
      message.hashCode,
      title,
      body,
      details,
      payload: jsonEncode(message.data),
    );
  }
}
