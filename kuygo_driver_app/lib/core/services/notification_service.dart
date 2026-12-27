import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart' show Firebase;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../firebase_options.dart';
import '../constants/app_constants.dart';
import 'api_service.dart';
import 'firebase_service.dart';

/// Navigator global agar notifikasi bisa membuka halaman tertentu.
final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

/// Handler pesan FCM saat aplikasi di background/terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  debugPrint('[KuyGo FCM] Pesan background: ${message.messageId}');
}

/// Service push notification: izin, token FCM, notifikasi foreground,
/// dan aksi saat notifikasi di-tap.
class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;
  String _role = 'passenger';
  StreamSubscription<String>? _tokenRefreshSub;
  StreamSubscription<RemoteMessage>? _onMessageSub;
  StreamSubscription<RemoteMessage>? _onMessageOpenedSub;
  StreamSubscription<User?>? _authSub;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    'kuygo_notifications',
    'Notifikasi KuyGo',
    description: 'Notifikasi status pesanan dan chat KuyGo',
    importance: Importance.high,
  );

  Future<void> init({String role = 'passenger'}) async {
    if (_initialized) return;
    _role = role;
    if (!FirebaseService.instance.isInitialized) {
      debugPrint(
        '[KuyGo FCM] Firebase belum dikonfigurasi, push notification dilewati.',
      );
      return;
    }

    try {
      FirebaseMessaging.onBackgroundMessage(
        firebaseMessagingBackgroundHandler,
      );
      await _initLocalNotifications();
      await _requestPermission();
      await _saveToken();

      // ignore: deprecated_member_use
      _tokenRefreshSub = FirebaseMessaging.instance.onTokenRefresh.listen(
        _uploadToken,
      );
      _onMessageSub = FirebaseMessaging.onMessage.listen(
        _showForegroundNotification,
      );
      _onMessageOpenedSub = FirebaseMessaging.onMessageOpenedApp.listen(
        _handleNotificationTap,
      );

      final initialMessage =
          await FirebaseMessaging.instance.getInitialMessage();
      if (initialMessage != null) {
        _handleNotificationTap(initialMessage);
      }

      _authSub = FirebaseService.instance.auth?.authStateChanges().listen(
        (user) {
          if (user != null) _saveToken();
        },
      );

      _initialized = true;
      debugPrint('[KuyGo FCM] Push notification siap.');
    } catch (e) {
      debugPrint('[KuyGo FCM] Gagal inisialisasi: $e');
    }
  }

  Future<void> _initLocalNotifications() async {
    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings();

    await _local.initialize(
      settings: const InitializationSettings(
        android: androidSettings,
        iOS: darwinSettings,
        macOS: darwinSettings,
      ),
      onDidReceiveNotificationResponse: (_) => _openNotificationsPage(),
    );

    await _local
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(_channel);
  }

  Future<void> _requestPermission() async {
    final settings = await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    debugPrint(
      '[KuyGo FCM] Status izin: ${settings.authorizationStatus}',
    );

    if (defaultTargetPlatform == TargetPlatform.android) {
      await _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.requestNotificationsPermission();
    }
  }

  Future<void> _saveToken() async {
    try {
      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token != null && token.isNotEmpty) {
        await _uploadToken(token);
      }
    } catch (e) {
      debugPrint('[KuyGo FCM] Gagal mengambil token: $e');
    }
  }

  Future<void> _uploadToken(String token) async {
    if (token.isEmpty) return;
    if (FirebaseService.instance.currentUid != null) {
      await FirebaseService.instance.saveFcmToken(token);
    }
    await ApiService.instance.registerDeviceToken(
      token: token,
      role: _role,
      platform: defaultTargetPlatform.name,
      email: FirebaseService.instance.currentUser?.email,
    );
  }

  Future<void> _showForegroundNotification(RemoteMessage message) async {
    final notification = message.notification;
    final title = notification?.title ??
        message.data['title']?.toString() ??
        'KuyGo';
    final body = notification?.body ?? message.data['body']?.toString() ?? '';

    await _local.show(
      id: message.hashCode,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          icon: '@mipmap/ic_launcher',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      payload: message.data['route']?.toString(),
    );
  }

  void _handleNotificationTap(RemoteMessage message) {
    debugPrint('[KuyGo FCM] Notifikasi dibuka: ${message.messageId}');
    _openNotificationsPage();
  }

  void _openNotificationsPage() {
    if (FirebaseService.instance.currentUid == null) return;
    final navigator = appNavigatorKey.currentState;
    navigator?.pushNamed(AppConstants.notificationRoute);
  }

  void dispose() {
    _tokenRefreshSub?.cancel();
    _onMessageSub?.cancel();
    _onMessageOpenedSub?.cancel();
    _authSub?.cancel();
  }
}
