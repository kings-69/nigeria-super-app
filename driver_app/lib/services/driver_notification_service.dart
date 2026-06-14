import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared/shared.dart';

/// Handles FCM token registration and message routing for the driver app.
/// Call [init] once after login. Background/terminated messages are handled
/// by the top-level [firebaseMessagingBackgroundHandler].
class DriverNotificationService {
  static final _messaging = FirebaseMessaging.instance;
  static final _db = FirebaseFirestore.instance;

  /// Register for notifications and save token to Firestore.
  static Future<void> init() async {
    if (kIsWeb) return; // FCM not supported on web

    // Request permission (iOS / macOS)
    await _messaging.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    // High-priority foreground notifications
    await _messaging.setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );

    await _registerToken();

    // Refresh token when it rotates
    _messaging.onTokenRefresh.listen(_saveToken);

    // Foreground messages
    FirebaseMessaging.onMessage.listen(_handleForeground);

    // App opened from background notification tap
    FirebaseMessaging.onMessageOpenedApp.listen(_handleOpen);

    // App opened from terminated state via notification
    final initial = await _messaging.getInitialMessage();
    if (initial != null) _handleOpen(initial);
  }

  static Future<void> _registerToken() async {
    try {
      final token = await _messaging.getToken();
      if (token != null) await _saveToken(token);
    } catch (e, s) {
      await LoggerService.error('DriverNotification', 'register_token_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
    }
  }

  static Future<void> _saveToken(String token) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await _db.collection('drivers').doc(uid).update({'fcm_token': token});
    } catch (e, s) {
      await LoggerService.error('DriverNotification', 'save_token_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
    }
  }

  static void _handleForeground(RemoteMessage message) {
    // Foreground messages are shown via setForegroundNotificationPresentationOptions.
    // Additional in-app handling (e.g. showing a banner) can be added here.
    LoggerService.info('DriverNotification', 'foreground_message',
        extra: {'type': message.data['type']},
        appName: 'driver');
  }

  static void _handleOpen(RemoteMessage message) {
    // Navigation on tap is handled by the home screen listening to Firestore.
    // Log the open event for analytics.
    LoggerService.info('DriverNotification', 'notification_opened',
        extra: {'type': message.data['type']},
        appName: 'driver');
  }
}

/// Must be a top-level function — registered in main.dart.
/// Handles FCM messages when the app is in the background or terminated.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Firebase is already initialised by the time this runs.
  // No UI work here — the system notification is shown automatically.
}
