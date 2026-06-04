import 'package:flutter/foundation.dart' show kIsWeb, debugPrint;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class LoggerService {
  static Future<void> log({
    required String level,
    required String screen,
    required String action,
    String? userId,
    String? errorMessage,
    StackTrace? stackTrace,
  }) async {
    final uid =
        userId ?? FirebaseAuth.instance.currentUser?.uid ?? 'unauthenticated';
    // SECURITY: Only log screen/action in debug builds — never log errorMessage to console.
    assert(() {
      debugPrint('[${level.toUpperCase()}] $screen → $action');
      return true;
    }());
    if (level != 'error' && level != 'warning') return;
    try {
      await FirebaseFirestore.instance.collection('app_logs').add({
        'level': level,
        'screen': screen,
        'action': action,
        'userId': uid,
        'platform': kIsWeb ? 'web' : 'mobile',
        'timestamp': FieldValue.serverTimestamp(),
        if (errorMessage != null) 'errorMessage': errorMessage,
        if (stackTrace != null)
          'stackTrace': stackTrace
              .toString()
              .substring(0, stackTrace.toString().length.clamp(0, 500)),
      });
    } catch (_) {}
  }

  static Future<void> info(String screen, String action, {String? userId}) =>
      log(level: 'info', screen: screen, action: action, userId: userId);

  static Future<void> error(String screen, String action,
          {String? userId, String? errorMessage, StackTrace? stackTrace}) =>
      log(
          level: 'error',
          screen: screen,
          action: action,
          userId: userId,
          errorMessage: errorMessage,
          stackTrace: stackTrace);
}
