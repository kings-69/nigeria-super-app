import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared/shared.dart';

// Background handler — must be top-level, no UI work here.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // System notification shown automatically. No logging of message content.
}

class NotificationService {
  static final _messaging = FirebaseMessaging.instance;

  static Future<void> initialize() async {
    if (kIsWeb) return;
    await _messaging.requestPermission(alert: true, badge: true, sound: true);
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    // Foreground: do NOT log notification title/body — may contain user PII.
    FirebaseMessaging.onMessage.listen((_) {
      // In-app banner handling can be added here without logging content.
    });
  }

  static Future<void> registerToken() async {
    if (kIsWeb) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final token = await _messaging.getToken();
      // SECURITY: Never log the FCM token — treat it as a credential.
      if (token == null) return;
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .set({'fcm_token': token}, SetOptions(merge: true));
      _messaging.onTokenRefresh.listen((t) async {
        try {
          await FirebaseFirestore.instance
              .collection('users')
              .doc(uid)
              .set({'fcm_token': t}, SetOptions(merge: true));
        } catch (e, s) {
          await LoggerService.error(
              'NotificationService', 'token_refresh_failed',
              userId: uid, errorMessage: e.toString(), stackTrace: s, appName: 'customer');
        }
      });
    } catch (e, s) {
      await LoggerService.error('NotificationService', 'register_token_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s, appName: 'customer');
    }
  }
}
