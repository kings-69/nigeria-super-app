import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared/shared.dart';

class DriverAuthService {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  String? _verificationId;

  Future<void> sendOTP({
    required String phoneNumber,
    required Function(String) onCodeSent,
    required Function(String) onError,
  }) async {
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (credential) async {
          await _auth.signInWithCredential(credential);
        },
        verificationFailed: (e) {
          LoggerService.error('DriverAuth', 'login_failed',
              errorMessage: e.code,
              appName: 'driver');
          onError('Could not send OTP. Please try again.');
        },
        codeSent: (verificationId, _) {
          _verificationId = verificationId;
          onCodeSent(verificationId);
        },
        codeAutoRetrievalTimeout: (verificationId) {
          _verificationId = verificationId;
        },
        timeout: const Duration(seconds: 60),
      );
    } catch (e, s) {
      await LoggerService.error('DriverAuth', 'send_otp_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      onError('Something went wrong. Please try again.');
    }
  }

  Future<UserCredential?> verifyOTP(String otp) async {
    if (_verificationId == null) {
      throw Exception('Session expired. Please request a new OTP.');
    }
    final credential = PhoneAuthProvider.credential(
      verificationId: _verificationId!,
      smsCode: otp,
    );
    try {
      final result = await _auth.signInWithCredential(credential);
      await LoggerService.info('DriverAuth', 'login', userId: result.user?.uid,
          appName: 'driver');
      return result;
    } on FirebaseAuthException catch (e, s) {
      await LoggerService.error('DriverAuth', 'verify_otp_failed',
          errorMessage: e.code, stackTrace: s,
          appName: 'driver');
      throw Exception('Invalid OTP. Please try again.');
    }
  }

  Future<UserCredential> createEmailPasswordAccount({
    required String email,
    required String password,
  }) async {
    try {
      final result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await LoggerService.info('DriverAuth', 'email_signup',
          userId: result.user?.uid,
          appName: 'driver');
      return result;
    } on FirebaseAuthException catch (e, s) {
      await LoggerService.error('DriverAuth', 'email_signup_failed',
          errorMessage: e.code, stackTrace: s,
          appName: 'driver');
      throw Exception('FirebaseAuthError: ${e.code} - ${e.message}');
    }
  }

  Future<void> createDriverProfile({
    required String uid,
    required String name,
    required String phone,
    required String email,
  }) async {
    final sanitisedName = name.trim();
    final sanitisedPhone = phone.trim();
    final sanitisedEmail = email.trim();
    if (sanitisedName.isEmpty || sanitisedName.length > 100) {
      throw Exception('Invalid name.');
    }
    if (sanitisedPhone.isNotEmpty &&
        !RegExp(r'^(?:\+234[0-9]{10}|0[0-9]{10})$').hasMatch(sanitisedPhone)) {
      throw Exception('Invalid Nigerian phone number.');
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(sanitisedEmail)) {
      throw Exception('Invalid email.');
    }
    try {
      final now = DateTime.now();
      await _db.collection('drivers').doc(uid).set({
        'id': uid,
        'uid': uid,
        'name': sanitisedName,
        'phone': sanitisedPhone,
        'email': sanitisedEmail,
        'role': 'driver',
        'status': DriverStatus.pending.name,
        'account_status': 'pending',
        'verification_status': 'pending',
        'rating': 0.0,
        'total_trips': 0,
        'createdAt': now.toIso8601String(),
        'created_at': now.toIso8601String(),
      });
      try {
        await _db.collection('app_stats').doc('totals').set({
          'totalDrivers': FieldValue.increment(1),
        }, SetOptions(merge: true));
      } catch (e) {
        await LoggerService.warning('DriverAuth', 'stats_increment_failed',
            userId: uid,
            errorMessage: e.toString(),
            extra: {
              'collection': 'drivers',
            },
            appName: 'driver');
      }
      await LoggerService.info('DriverAuth', 'signup', userId: uid,
          appName: 'driver');
    } catch (e, s) {
      await LoggerService.error('DriverAuth', 'create_profile_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      rethrow;
    }
  }

  Future<DriverModel?> getDriverProfile(String uid) async {
    try {
      final doc = await _db.collection('drivers').doc(uid).get();
      if (!doc.exists) return null;
      return DriverModel.fromMap(doc.data()!);
    } catch (e, s) {
      await LoggerService.error('DriverAuth', 'get_profile_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      return null;
    }
  }

  Stream<DriverModel?> driverProfileStream(String uid) {
    return _db.collection('drivers').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return DriverModel.fromMap(doc.data()!);
    });
  }

  Future<bool> hasSubmittedRequiredDocuments(String uid) async {
    try {
      final doc = await _db.collection('drivers').doc(uid).get();
      final data = doc.data();
      if (data == null) return false;
      final docs = data['documents'] as Map<String, dynamic>? ?? {};
      final idPhotoUrl = docs['id_photo_base64'] as String? ??
          docs['id_photo_url'] as String? ??
          docs['gov_id_url'] as String? ??
          '';
      final vehiclePhotoUrl = docs['vehicle_photo_base64'] as String? ??
          docs['vehicle_photo_url'] as String? ??
          '';
      final licensePhotoUrl = docs['license_photo_base64'] as String? ??
          docs['license_photo_url'] as String? ??
          docs['license_url'] as String? ??
          '';
      final nin = docs['nin'] as String? ?? data['nin'] as String? ?? '';
      final plate = docs['plate_number'] as String? ??
          data['vehicle_plate'] as String? ??
          '';
      final vehicleType = docs['vehicle_type'] as String? ??
          data['vehicle_type'] as String? ??
          '';
      return idPhotoUrl.isNotEmpty &&
          vehiclePhotoUrl.isNotEmpty &&
          licensePhotoUrl.isNotEmpty &&
          nin.trim().isNotEmpty &&
          plate.trim().isNotEmpty &&
          vehicleType.trim().isNotEmpty;
    } catch (e, s) {
      await LoggerService.error('DriverAuth', 'check_documents_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      return false;
    }
  }

  Future<String> getVerificationStatus(String uid) async {
    try {
      final doc = await _db.collection('drivers').doc(uid).get();
      return doc.data()?['verification_status'] as String? ?? 'pending';
    } catch (e, s) {
      await LoggerService.error('DriverAuth', 'check_verification_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      return 'pending';
    }
  }

  Future<void> signOut() async {
    await LoggerService.info('DriverAuth', 'logout',
        userId: _auth.currentUser?.uid,
        appName: 'driver');
    await _auth.signOut();
  }

  /// Cryptographically random referral code.
  String generateReferralCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rng = Random.secure();
    return List.generate(8, (_) => chars[rng.nextInt(chars.length)]).join();
  }
}
