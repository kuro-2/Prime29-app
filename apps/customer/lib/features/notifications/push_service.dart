import 'dart:async';

import 'package:customer/app/router.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prime29_data/prime29_data.dart';

/// Firebase options from dart-defines (no google-services files needed).
FirebaseOptions? firebaseOptionsFromEnv() {
  const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
  const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  const androidAppId = String.fromEnvironment('FIREBASE_ANDROID_APP_ID');
  const iosAppId = String.fromEnvironment('FIREBASE_IOS_APP_ID');
  final appId = defaultTargetPlatform == TargetPlatform.iOS
      ? iosAppId
      : androidAppId;
  if (kIsWeb || apiKey.isEmpty || appId.isEmpty || projectId.isEmpty) {
    return null;
  }
  return FirebaseOptions(
    apiKey: apiKey,
    appId: appId,
    messagingSenderId: senderId,
    projectId: projectId,
    iosBundleId: 'com.prime29.customer',
  );
}

const _channel = AndroidNotificationChannel(
  'order_updates',
  'Order updates',
  description: 'Status changes for your orders.',
  importance: Importance.high,
);

/// Push notifications for order updates. Silent no-op until Firebase is
/// configured. Permission is asked after the first order (not at launch).
class PushService {
  new(this._ref);

  final Ref _ref;
  final _local = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  StreamSubscription<String>? _tokenSub;

  bool get isConfigured => firebaseOptionsFromEnv() != null;

  Future<void> init() async {
    final options = firebaseOptionsFromEnv();
    if (options == null || _ready) return;
    try {
      await Firebase.initializeApp(options: options);
    } on Object catch (e) {
      debugPrint('Firebase init failed: $e');
      return;
    }
    _ready = true;
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (r) => _open(r.payload),
    );
    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);

    // iOS shows banners itself; Android needs a local notification.
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
          alert: true,
          badge: true,
          sound: true,
        );
    FirebaseMessaging.onMessage.listen(_showForeground);
    FirebaseMessaging.onMessageOpenedApp.listen(
      (m) => _open(m.data['order_id'] as String?),
    );
    final initial = await FirebaseMessaging.instance.getInitialMessage();
    if (initial != null) _open(initial.data['order_id'] as String?);

    // Keep the token fresh when already allowed.
    final settings = await FirebaseMessaging.instance.getNotificationSettings();
    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      await _register();
    }
  }

  /// Re-saves the token for a newly signed-in user (if already allowed).
  Future<void> onSignedIn() async {
    if (!_ready) return;
    final settings = await FirebaseMessaging.instance.getNotificationSettings();
    if (settings.authorizationStatus == AuthorizationStatus.authorized ||
        settings.authorizationStatus == AuthorizationStatus.provisional) {
      await _register();
    }
  }

  /// Asks for permission (iOS prompt / Android 13+) and saves the token.
  Future<bool> requestPermission() async {
    if (!_ready) return false;
    final s = await FirebaseMessaging.instance.requestPermission();
    final ok =
        s.authorizationStatus == AuthorizationStatus.authorized ||
        s.authorizationStatus == AuthorizationStatus.provisional;
    if (ok) await _register();
    return ok;
  }

  Future<void> _register() async {
    // FCM registration tokens are what the HTTP v1 sender targets; the
    // FID register() API is adopted once verified with the live project.
    // ignore: deprecated_member_use
    final token = await FirebaseMessaging.instance.getToken();
    if (token != null) await _save(token);
    await _tokenSub?.cancel();
    // Token refreshes; see the note on getToken above.
    // ignore: deprecated_member_use
    _tokenSub = FirebaseMessaging.instance.onTokenRefresh.listen(
      (t) => unawaited(_save(t)),
    );
  }

  Future<void> _save(String token) async {
    await _ref
        .read(ordersRepositoryProvider)
        .registerDevice(
          token: token,
          platform: defaultTargetPlatform == TargetPlatform.iOS
              ? 'ios'
              : 'android',
        );
  }

  Future<void> _showForeground(RemoteMessage m) async {
    final n = m.notification;
    if (n == null || defaultTargetPlatform == TargetPlatform.iOS) return;
    await _local.show(
      id: m.hashCode,
      title: n.title,
      body: n.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: m.data['order_id'] as String?,
    );
  }

  void _open(String? orderId) {
    if (orderId == null || orderId.isEmpty) return;
    _ref.read(routerProvider).go(OrderRoute(id: orderId).location);
  }
}

final pushServiceProvider = Provider<PushService>(PushService.new);
