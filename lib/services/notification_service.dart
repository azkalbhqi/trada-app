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

  Future<void>? _initFuture;
  bool _ready = false;
  String? _initError;
  String? _currentToken;
  String _lastSyncStatus = 'Pending';
  int? _pendingTabIndex;
  void Function(int tabIndex)? onNavigateTab;
  StreamSubscription<String>? _tokenRefreshSub;

  bool get isReady => _ready;
  String? get currentToken => _currentToken;
  String get lastSyncStatus => _lastSyncStatus;

  Future<void> init() {
    if (_ready) return Future.value();
    return _initFuture ??= _performInit().whenComplete(() {
      if (!_ready) _initFuture = null;
    });
  }

  Future<void> _performInit() async {
    try {
      await Firebase.initializeApp().timeout(const Duration(seconds: 8));
    } catch (e) {
      _initError = e.toString();
      _lastSyncStatus = 'Firebase init failed: $e';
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
    unawaited(androidPlugin?.requestNotificationsPermission());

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

    // ignore: deprecated_member_use
    _tokenRefreshSub ??= messaging.onTokenRefresh.listen((newToken) {
      _currentToken = newToken;
      _sendTokenToBackend(newToken);
    });

    _ready = true;
    _initError = null;
    unawaited(syncTokenWithBackend());
  }

  int? consumePendingTab() {
    final tab = _pendingTabIndex;
    _pendingTabIndex = null;
    return tab;
  }

  Future<String> syncTokenWithBackend() async {
    await init();
    if (!_ready) {
      _lastSyncStatus = _initError != null
          ? 'Firebase init failed: $_initError'
          : 'Firebase not initialized';
      return _lastSyncStatus;
    }
    try {
      // ignore: deprecated_member_use
      final token = _currentToken ?? await FirebaseMessaging.instance.getToken();
      if (token == null || token.isEmpty) {
        _lastSyncStatus = 'FCM token unavailable';
        return _lastSyncStatus;
      }
      _currentToken = token;
      await _sendTokenToBackend(token);
      return _lastSyncStatus;
    } catch (e) {
      _lastSyncStatus = 'Sync error: $e';
      return _lastSyncStatus;
    }
  }

  Future<void> unregisterFromBackend() async {
    if (!_ready) return;
    try {
      // ignore: deprecated_member_use
      final token = _currentToken ?? await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await ApiClient.instance.delete(
          '/auth/device-token',
          body: {'token': token},
        );
      }
      _currentToken = null;
      // ignore: deprecated_member_use
      await FirebaseMessaging.instance.deleteToken();
    } catch (_) {}
  }

  Future<void> _sendTokenToBackend(String token) async {
    final accessToken = await ApiClient.instance.getAccessToken();
    if (accessToken == null || accessToken.isEmpty) {
      _lastSyncStatus = 'No access token (not signed in)';
      return;
    }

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
      _lastSyncStatus = 'Synced with backend';
    } catch (e) {
      _lastSyncStatus = 'Backend error: $e';
    }
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ?? message.data['title']?.toString();
    final body = notification?.body ?? message.data['body']?.toString();
    if (title == null && body == null) return;

    final type = message.data['type']?.toString();
    await _localNotifications.show(
      id: message.hashCode,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.max,
          priority: Priority.max,
          playSound: true,
          enableVibration: true,
          visibility: NotificationVisibility.public,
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
