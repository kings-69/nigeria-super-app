import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared/shared.dart';
import 'notification_service.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String? _verificationId;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<void> sendOTP({
    required String phoneNumber,
    required Function(String) onCodeSent,
    required Function(String) onError,
  }) async {
    try {
      await _auth.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        verificationCompleted: (PhoneAuthCredential credential) async {
          await _auth.signInWithCredential(credential);
        },
        verificationFailed: (FirebaseAuthException e) {
          // Log full error internally; show only generic message to user.
          LoggerService.error('AuthService', 'login_failed',
              errorMessage: e.code);
          onError('Could not send OTP. Please try again.');
        },
        codeSent: (String verificationId, int? resendToken) {
          _verificationId = verificationId;
          onCodeSent(verificationId);
        },
        codeAutoRetrievalTimeout: (String verificationId) {
          _verificationId = verificationId;
        },
        timeout: const Duration(seconds: 60),
      );
    } catch (e, s) {
      await LoggerService.error('AuthService', 'send_otp_failed',
          errorMessage: e.toString(), stackTrace: s);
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
      await LoggerService.info('AuthService', 'login',
          userId: result.user?.uid);
      await NotificationService.registerToken();
      return result;
    } on FirebaseAuthException catch (e, s) {
      await LoggerService.error('AuthService', 'verify_otp_failed',
          errorMessage: e.code, stackTrace: s);
      // Rethrow a sanitised exception — no Firebase codes reach the UI.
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
      await LoggerService.info('AuthService', 'email_signup',
          userId: result.user?.uid);
      await NotificationService.registerToken();
      return result;
    } on FirebaseAuthException catch (e, s) {
      await LoggerService.error('AuthService', 'email_signup_failed',
          errorMessage: e.code, stackTrace: s);
      throw Exception('Registration failed. Please try again.');
    }
  }

  Future<void> createUserProfile({
    required String uid,
    required String name,
    required String phone,
    String? email,
  }) async {
    // Validate inputs server-side before writing.
    final sanitisedName = name.trim();
    final sanitisedPhone = phone.trim();
    if (sanitisedName.isEmpty || sanitisedName.length > 100) {
      throw Exception('Invalid name.');
    }
    // Phone is optional when signing up via a social provider.
    if (sanitisedPhone.isNotEmpty &&
        !RegExp(r'^\+234[0-9]{10}$').hasMatch(sanitisedPhone) &&
        !RegExp(r'^0[0-9]{10}$').hasMatch(sanitisedPhone)) {
      throw Exception('Invalid Nigerian phone number.');
    }

    final sanitisedEmail = email?.trim() ?? '';
    if (sanitisedEmail.isNotEmpty &&
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(sanitisedEmail)) {
      throw Exception('Invalid email.');
    }

    final referralCode = _generateReferralCode();
    final user = UserModel(
      id: uid,
      name: sanitisedName,
      phone: sanitisedPhone,
      email: sanitisedEmail,
      walletBalance: 0.0,
      referralCode: referralCode,
      createdAt: DateTime.now(),
    );
    try {
      await _firestore.collection('users').doc(uid).set({
        ...user.toMap(),
        'uid': uid,
        'createdAt': user.createdAt.toIso8601String(),
        'role': 'customer',
        'status': 'pending',
        'account_status': 'pending',
      });
      try {
        await _firestore.collection('app_stats').doc('totals').set({
          'totalCustomers': FieldValue.increment(1),
        }, SetOptions(merge: true));
      } catch (e) {
        await LoggerService.warning('AuthService', 'stats_increment_failed',
            userId: uid,
            errorMessage: e.toString(),
            extra: {
              'collection': 'users',
            });
      }
      await LoggerService.info('AuthService', 'signup', userId: uid);
    } catch (e, s) {
      await LoggerService.error('AuthService', 'create_profile_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s);
      rethrow;
    }
  }

  Future<UserModel?> getUserProfile(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) return null;
      return UserModel.fromMap(doc.data()!);
    } catch (e, s) {
      await LoggerService.error('AuthService', 'get_profile_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s);
      return null;
    }
  }

  Future<void> signOut() async {
    final uid = _auth.currentUser?.uid;
    await LoggerService.info('AuthService', 'logout', userId: uid);
    await _auth.signOut();
  }

  /// Cryptographically random 6-character referral code.
  String _generateReferralCode() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final rng = Random.secure();
    return List.generate(6, (_) => chars[rng.nextInt(chars.length)]).join();
  }
}
