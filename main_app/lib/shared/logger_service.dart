import 'dart:io';
import 'package:flutter/foundation.dart';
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
    Map<String, dynamic>? extra,
    String? appName,
  }) async {
    final uid = userId ??
        FirebaseAuth.instance.currentUser?.uid ??
        'unauthenticated';

    final String platform = kIsWeb ? 'web' : Platform.operatingSystem;

    // SECURITY: Only log to console in debug builds.
    // Never log errorMessage (may contain user data, tokens, or stack traces).
    assert(() {
      debugPrint('[${level.toUpperCase()}] $screen → $action');
      return true;
    }());

    // Only persist warnings and errors to Firestore.
    if (level != 'error' && level != 'warning') return;

    try {
      final entry = <String, dynamic>{
        'level': level,
        'screen': screen,
        'action': action,
        'userId': uid,
        'platform': platform,
        'timestamp': FieldValue.serverTimestamp(),
        // Truncate error messages — never store full stack traces with file paths.
        if (errorMessage != null)
          'errorMessage': errorMessage.length > 200
              ? errorMessage.substring(0, 200)
              : errorMessage,
        if (stackTrace != null)
          'stackTrace': stackTrace.toString().substring(
              0, stackTrace.toString().length.clamp(0, 300)),
        if (appName != null) 'appName': appName,
        ...?extra,
      };
      await FirebaseFirestore.instance.collection('app_logs').add(entry);
    } catch (_) {}
  }

  static Future<void> debug(String screen, String action,
          {String? userId, String? appName}) =>
      log(
          level: 'debug',
          screen: screen,
          action: action,
          userId: userId,
          appName: appName);

  static Future<void> info(String screen, String action,
          {String? userId, Map<String, dynamic>? extra, String? appName}) =>
      log(
          level: 'info',
          screen: screen,
          action: action,
          userId: userId,
          extra: extra,
          appName: appName);

  static Future<void> warning(String screen, String action,
          {String? userId,
          String? errorMessage,
          Map<String, dynamic>? extra,
          String? appName}) =>
      log(
          level: 'warning',
          screen: screen,
          action: action,
          userId: userId,
          errorMessage: errorMessage,
          extra: extra,
          appName: appName);

  static Future<void> error(String screen, String action,
          {String? userId,
          String? errorMessage,
          StackTrace? stackTrace,
          Map<String, dynamic>? extra,
          String? appName}) =>
      log(
          level: 'error',
          screen: screen,
          action: action,
          userId: userId,
          errorMessage: errorMessage,
          stackTrace: stackTrace,
          extra: extra,
          appName: appName);
}
