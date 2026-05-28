import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared/shared.dart';

class SocialAuthService {
  static final _auth = FirebaseAuth.instance;
  static final _db = FirebaseFirestore.instance;

  /// Returns true if this is a new user (first sign-in).
  static Future<bool> signInWithGoogle() async {
    try {
      UserCredential cred;
      if (kIsWeb) {
        final provider = GoogleAuthProvider();
        cred = await _auth.signInWithPopup(provider);
      } else {
        final googleUser = await GoogleSignIn().signIn();
        if (googleUser == null) return false;
        final googleAuth = await googleUser.authentication;
        final credential = GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        );
        cred = await _auth.signInWithCredential(credential);
      }
      if (cred.additionalUserInfo?.isNewUser == true) {
        await _ensureCustomerProfile(cred.user!);
      }
      return cred.user != null;
    } catch (e, s) {
      await LoggerService.error('SocialAuth', 'google_signin_failed',
          errorMessage: e.toString(), stackTrace: s);
      rethrow;
    }
  }

  static Future<bool> signInWithApple() async {
    try {
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );
      final oauthCredential = OAuthProvider('apple.com').credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode,
      );
      final cred = await _auth.signInWithCredential(oauthCredential);
      if (cred.additionalUserInfo?.isNewUser == true) {
        await _ensureCustomerProfile(cred.user!,
            displayName:
                '${appleCredential.givenName ?? ''} ${appleCredential.familyName ?? ''}'
                    .trim());
      }
      return cred.user != null;
    } catch (e, s) {
      await LoggerService.error('SocialAuth', 'apple_signin_failed',
          errorMessage: e.toString(), stackTrace: s);
      rethrow;
    }
  }

  static Future<void> _ensureCustomerProfile(User user,
      {String? displayName}) async {
    final doc = await _db.collection('users').doc(user.uid).get();
    if (doc.exists) return;
    await _db.collection('users').doc(user.uid).set({
      'id': user.uid,
      'uid': user.uid,
      'name': displayName ?? user.displayName ?? 'Customer',
      'email': user.email ?? '',
      'phone': user.phoneNumber ?? '',
      'role': 'customer',
      'status': 'pending',
      'account_status': 'pending',
      'wallet_balance': 0.0,
      'referral_code': '',
      'createdAt': DateTime.now().toIso8601String(),
      'created_at': DateTime.now().toIso8601String(),
    });
    await LoggerService.info('SocialAuth', 'customer_created',
        userId: user.uid);
  }
}
