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
          email: email, password: password);
      if (cred.user == null) return false;
      final doc = await _db.collection('admins').doc(cred.user!.uid).get();
      if (!doc.exists || doc.data()?['role'] != 'admin') {
        await _auth.signOut();
        await LoggerService.warning('AdminService', 'login_denied',
            userId: cred.user!.uid,
            errorMessage: 'User not in admins collection');
        return false;
      }
      await LoggerService.info('AdminService', 'login', userId: cred.user!.uid);
      return true;
    } catch (e, s) {
      await LoggerService.error('AdminService', 'login_failed',
          errorMessage: e.toString(), stackTrace: s);
      rethrow;
    }
  }

  static Future<void> logout() async {
    await LoggerService.info('AdminService', 'logout',
        userId: _auth.currentUser?.uid);
    await _auth.signOut();
  }

  static Stream<User?> get authState => _auth.authStateChanges();

  static Future<bool> isAdmin(String uid) async {
    try {
      final doc = await _db.collection('admins').doc(uid).get();
      return doc.exists && doc.data()?['role'] == 'admin';
    } catch (e, s) {
      await LoggerService.error('AdminService', 'is_admin_check_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s);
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

    try {
      // Try fast path: single document read
      final statsDoc = await _db.collection('app_stats').doc('totals').get();
      if (statsDoc.exists) {
        final data = statsDoc.data()!;
        // Also get live counts for today/week/month (still needed)
        final now = DateTime.now();
        final todayStart =
            DateTime(now.year, now.month, now.day).toIso8601String();
        final weekStart =
            now.subtract(const Duration(days: 7)).toIso8601String();

        final todaySnap = await _db
            .collection('rides')
            .where('created_at', isGreaterThanOrEqualTo: todayStart)
            .get();
        final weekSnap = await _db
            .collection('rides')
            .where('created_at', isGreaterThanOrEqualTo: weekStart)
            .get();
        final onlineSnap = await _db
            .collection('drivers')
            .where('is_online', isEqualTo: true)
            .get();
        final pendingSnap = await _db
            .collection('drivers')
            .where('status', isEqualTo: 'pending')
            .get();

        final result = {
          'rides_today': todaySnap.docs.length,
          'rides_week': weekSnap.docs.length,
          'rides_month': (data['totalRides'] ?? 0),
          'drivers_online': onlineSnap.docs.length,
          'pending_approvals': pendingSnap.docs.length,
          'revenue_month': (data['totalRevenue'] ?? 0.0).toDouble(),
          'commission_month': ((data['totalRevenue'] ?? 0.0) * 0.20).toDouble(),
        };
        _statsCache = result;
        _statsCacheTime = DateTime.now();
        return result;
      }
    } catch (_) {}

    // Fallback: count collections directly
    try {
      final now = DateTime.now();
      final todayStart =
          DateTime(now.year, now.month, now.day).toIso8601String();
      final weekStart = now.subtract(const Duration(days: 7)).toIso8601String();

      final results = await Future.wait([
        _db
            .collection('rides')
            .where('created_at', isGreaterThanOrEqualTo: todayStart)
            .get(),
        _db
            .collection('rides')
            .where('created_at', isGreaterThanOrEqualTo: weekStart)
            .get(),
        _db
            .collection('rides')
            .where('created_at',
                isGreaterThanOrEqualTo:
                    DateTime(now.year, now.month, 1).toIso8601String())
            .get(),
        _db.collection('drivers').where('is_online', isEqualTo: true).get(),
        _db.collection('drivers').where('status', isEqualTo: 'pending').get(),
      ]);

      final monthRides = (results[2] as QuerySnapshot).docs;
      double revenue = 0;
      double commission = 0;
      for (final d in monthRides) {
        final data = d.data() as Map<String, dynamic>;
        if (data['status'] == 'completed') {
          final fare = (data['fare'] ?? 0).toDouble();
          revenue += fare;
          commission += fare * 0.20;
        }
      }

      final result = {
        'rides_today': (results[0] as QuerySnapshot).docs.length,
        'rides_week': (results[1] as QuerySnapshot).docs.length,
        'rides_month': monthRides.length,
        'drivers_online': (results[3] as QuerySnapshot).docs.length,
        'pending_approvals': (results[4] as QuerySnapshot).docs.length,
        'revenue_month': revenue,
        'commission_month': commission,
      };
      _statsCache = result;
      _statsCacheTime = DateTime.now();
      return result;
    } catch (e, s) {
      await LoggerService.error('AdminService', 'get_dashboard_stats_failed',
          errorMessage: e.toString(), stackTrace: s);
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
