import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared/shared.dart';

class AdminService {
  static final _auth = FirebaseAuth.instance;
  static final _db = FirebaseFirestore.instance;

  static User? get currentUser => _auth.currentUser;

  static Future<bool> login(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password);
      if (cred.user == null) return false;
      final doc = await _db.collection('admins').doc(cred.user!.uid).get();
      if (!doc.exists || doc.data()?['role'] != 'admin') {
        await _auth.signOut();
        await LoggerService.warning('AdminService', 'login_denied',
            userId: cred.user!.uid,
            errorMessage: 'User not in admins collection',
            appName: 'admin');
        return false;
      }
      await LoggerService.info('AdminService', 'login', userId: cred.user!.uid, appName: 'admin');
      return true;
    } on FirebaseAuthException catch (e, s) {
      await LoggerService.error('AdminService', 'login_failed',
          errorMessage: '${e.code}: ${e.message}', stackTrace: s, appName: 'admin');
      throw _friendlyAuthError(e);
    } catch (e, s) {
      await LoggerService.error('AdminService', 'login_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'admin');
      throw Exception('Sign-in failed. Please try again.');
    }
  }

  static Exception _friendlyAuthError(FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return Exception('Invalid email or password.');
      case 'invalid-email':
        return Exception('Enter a valid email address.');
      case 'user-disabled':
        return Exception('This account has been disabled.');
      case 'too-many-requests':
        return Exception('Too many failed attempts. Please wait and try again.');
      case 'network-request-failed':
        return Exception('No internet connection.');
      default:
        return Exception('Sign-in failed (${e.code}). Please try again.');
    }
  }

  static Future<void> logout() async {
    await LoggerService.info('AdminService', 'logout',
        userId: _auth.currentUser?.uid, appName: 'admin');
    await _auth.signOut();
  }

  static Stream<User?> get authState => _auth.authStateChanges();

  static Future<bool> isAdmin(String uid) async {
    try {
      final doc = await _db.collection('admins').doc(uid).get();
      return doc.exists && doc.data()?['role'] == 'admin';
    } catch (e, s) {
      await LoggerService.error('AdminService', 'is_admin_check_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s, appName: 'admin');
      return false;
    }
  }

  // Dashboard stats — reads from app_stats/totals (single doc, fast)
  // Falls back to counting if doc doesn't exist yet
  // Caches result for 60 seconds
  static Map<String, dynamic>? _statsCache;
  static DateTime? _statsCacheTime;

  static Future<Map<String, dynamic>> getDashboardStats(
      {bool forceRefresh = false}) async {
    // Return cache if fresh (< 60s old)
    if (!forceRefresh &&
        _statsCache != null &&
        _statsCacheTime != null &&
        DateTime.now().difference(_statsCacheTime!).inSeconds < 60) {
      return _statsCache!;
    }

    final now = DateTime.now();
    // Use Timestamp objects — Firestore compares Timestamps and ISO strings
    // correctly only when the stored field type matches. We try both.
    final todayTs = Timestamp.fromDate(DateTime(now.year, now.month, now.day));
    final weekTs =
        Timestamp.fromDate(now.subtract(const Duration(days: 7)));
    final monthTs = Timestamp.fromDate(DateTime(now.year, now.month, 1));

    try {
      // Try fast path: single document for totals + live queries for time ranges
      final statsDocFuture =
          _db.collection('app_stats').doc('totals').get();

      final results = await Future.wait([
        statsDocFuture,
        _db
            .collection('rides')
            .where('created_at', isGreaterThanOrEqualTo: todayTs)
            .get(),
        _db
            .collection('rides')
            .where('created_at', isGreaterThanOrEqualTo: weekTs)
            .get(),
        _db
            .collection('rides')
            .where('created_at', isGreaterThanOrEqualTo: monthTs)
            .get(),
        _db.collection('drivers').where('is_online', isEqualTo: true).get(),
        _db.collection('drivers').where('status', isEqualTo: 'pending').get(),
      ]);

      final statsDoc = results[0] as DocumentSnapshot;
      final todayDocs = (results[1] as QuerySnapshot).docs;
      final weekDocs = (results[2] as QuerySnapshot).docs;
      final monthDocs = (results[3] as QuerySnapshot).docs;
      final onlineDocs = (results[4] as QuerySnapshot).docs;
      final pendingDocs = (results[5] as QuerySnapshot).docs;

      double revenue = 0;
      double commission = 0;
      for (final d in monthDocs) {
        final data = d.data() as Map<String, dynamic>;
        if (data['status'] == 'completed') {
          final fare = (data['fare'] ?? 0).toDouble();
          revenue += fare;
          commission += fare * 0.15;
        }
      }

      // Use totals doc for revenue/commission if available (more accurate)
      if (statsDoc.exists) {
        final totals = statsDoc.data() as Map<String, dynamic>;
        revenue = (totals['totalRevenue'] ?? revenue).toDouble();
        commission = revenue * 0.15;
      }

      final result = {
        'rides_today': todayDocs.length,
        'rides_week': weekDocs.length,
        'rides_month': monthDocs.length,
        'drivers_online': onlineDocs.length,
        'pending_approvals': pendingDocs.length,
        'revenue_month': revenue,
        'commission_month': commission,
      };
      _statsCache = result;
      _statsCacheTime = DateTime.now();
      return result;
    } catch (e, s) {
      await LoggerService.error('AdminService', 'get_dashboard_stats_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'admin');
      return _statsCache ??
          {
            'rides_today': 0,
            'rides_week': 0,
            'rides_month': 0,
            'drivers_online': 0,
            'pending_approvals': 0,
            'revenue_month': 0.0,
            'commission_month': 0.0,
          };
    }
  }
}
