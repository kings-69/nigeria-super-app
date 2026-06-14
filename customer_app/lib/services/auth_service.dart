import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared/shared.dart';

class AuthService {
  final _auth = FirebaseAuth.instance;
  final _db = FirebaseFirestore.instance;

  String? _verificationId;

  User? get currentUser => _auth.currentUser;
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<UserCredential> signUpWithEmail(
      String email, String password, String name) async {
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
          email: email.trim(), password: password);
      await writeProfile(cred.user!.uid, name: name, email: email.trim());
      await LoggerService.info('AuthService', 'email_signup',
          userId: cred.user!.uid, appName: 'customer');
      return cred;
    } catch (e, s) {
      await LoggerService.error('AuthService', 'email_signup_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'customer');
      rethrow;
    }
  }

  Future<UserCredential> signInWithEmail(String email, String password) async {
    try {
      final cred = await _auth.signInWithEmailAndPassword(
          email: email.trim(), password: password);
      await LoggerService.info('AuthService', 'email_signin',
          userId: cred.user!.uid, appName: 'customer');
      return cred;
    } catch (e, s) {
      await LoggerService.error('AuthService', 'email_signin_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'customer');
      rethrow;
    }
  }

  Future<void> sendOTP(
    String phoneNumber, {
    required void Function(String verificationId) onCodeSent,
    required void Function(String error) onError,
  }) async {
    await _auth.verifyPhoneNumber(
      phoneNumber: phoneNumber,
      verificationCompleted: (credential) async {
        await _auth.signInWithCredential(credential);
      },
      verificationFailed: (e) => onError(e.message ?? 'OTP failed'),
      codeSent: (verificationId, _) {
        _verificationId = verificationId;
        onCodeSent(verificationId);
      },
      codeAutoRetrievalTimeout: (verificationId) =>
          _verificationId = verificationId,
      timeout: const Duration(seconds: 60),
    );
  }

  Future<UserCredential> verifyOTP(String smsCode, String name) async {
    if (_verificationId == null) {
      throw Exception('Session expired. Please request a new OTP.');
    }
    final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!, smsCode: smsCode);
    final result = await _auth.signInWithCredential(credential);
    if (await isNewUser(result.user!)) {
      await writeProfile(result.user!.uid,
          name: name, phone: result.user!.phoneNumber ?? '');
    }
    return result;
  }

  Future<void> signOut() => _auth.signOut();

  Future<bool> isNewUser(User user) async {
    final doc = await _db.collection('users').doc(user.uid).get();
    return !doc.exists;
  }

  Future<Map<String, dynamic>?> getUserProfile(String uid) async {
    final doc = await _db.collection('users').doc(uid).get();
    return doc.exists ? doc.data() : null;
  }


  Future<void> writeProfile(String uid,
      {String name = '', String email = '', String phone = ''}) async {
    await _db.collection('users').doc(uid).set({
      'uid': uid,
      'name': name,
      'email': email,
      'phone': phone,
      'role': 'customer',
      'account_status': 'active',
      'wallet_balance': 0,
      'createdAt': DateTime.now().toIso8601String(),
    });
  }
}
