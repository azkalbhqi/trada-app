import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'api_client.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp();
  } catch (_) {}
}

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'trada_alerts',
    'TRADA Signals & Briefings',
    description: 'Notifications for new trading signals and market information.',
    importance: Importance.high,
  );

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _ready = false;
  String? _currentToken;
  int? _pendingTabIndex;
  void Function(int tabIndex)? onNavigateTab;
  StreamSubscription<String>? _tokenRefreshSub;

  Future<void> init() async {
    if (_ready) return;
    try {
      await Firebase.initializeApp().timeout(const Duration(seconds: 5));
    } catch (_) {
      // Firebase config missing or timed out; skip safely so app never blocks.
      return;
    }

    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
    );

    await _localNotifications.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: (details) {
        _handlePayloadType(details.payload);
      },
    );

    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidPlugin?.createNotificationChannel(_channel);

    final messaging = FirebaseMessaging.instance;
    unawaited(
      messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      ),
    );
    unawaited(
      messaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      ),
    );

    FirebaseMessaging.onMessage.listen(_showForegroundNotification);
    FirebaseMessaging.onMessageOpenedApp.listen(_handleRemoteMessageTap);

    final initialMsg = await messaging.getInitialMessage();
    if (initialMsg != null) {
      _handleRemoteMessageTap(initialMsg);
    }

    _tokenRefreshSub ??= messaging.onRegistered.listen((newToken) {
      _currentToken = newToken;
      _sendTokenToBackend(newToken);
    });

    _ready = true;
    unawaited(messaging.register().catchError((_) {}));
  }

  int? consumePendingTab() {
    final tab = _pendingTabIndex;
    _pendingTabIndex = null;
    return tab;
  }

  Future<void> syncTokenWithBackend() async {
    if (!_ready) return;
    try {
      if (_currentToken != null && _currentToken!.isNotEmpty) {
        await _sendTokenToBackend(_currentToken!);
      } else {
        await FirebaseMessaging.instance.register();
      }
    } catch (_) {}
  }

  Future<void> unregisterFromBackend() async {
    if (!_ready) return;
    try {
      final token = _currentToken;
      if (token != null && token.isNotEmpty) {
        await ApiClient.instance.delete(
          '/auth/device-token',
          body: {'token': token},
        );
      }
      _currentToken = null;
      await FirebaseMessaging.instance.unregister();
    } catch (_) {}
  }

  Future<void> _sendTokenToBackend(String token) async {
    final accessToken = await ApiClient.instance.getAccessToken();
    if (accessToken == null || accessToken.isEmpty) return;

    final platform = kIsWeb
        ? 'web'
        : defaultTargetPlatform == TargetPlatform.iOS
            ? 'ios'
            : 'android';

    try {
      await ApiClient.instance.post(
        '/auth/device-token',
        body: {
          'token': token,
          'platform': platform,
        },
      );
    } catch (_) {}
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    final type = message.data['type']?.toString();
    await _localNotifications.show(
      id: message.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: const DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: type,
    );
  }

  void _handleRemoteMessageTap(RemoteMessage message) {
    _handlePayloadType(message.data['type']?.toString());
  }

  void _handlePayloadType(String? type) {
    int? targetTab;
    if (type == 'information') {
      targetTab = 2;
    } else if (type == 'signal') {
      targetTab = 3;
    }
    if (targetTab == null) return;

    if (onNavigateTab != null) {
      onNavigateTab!(targetTab);
    } else {
      _pendingTabIndex = targetTab;
    }
  }
}

