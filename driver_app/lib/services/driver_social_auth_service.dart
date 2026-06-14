import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:shared/shared.dart';

class DriverSocialAuthService {
  static final _auth = FirebaseAuth.instance;
  static final _db = FirebaseFirestore.instance;

  /// Returns true if new user (needs to complete registration).
  static Future<bool> signInWithGoogle() async {
    try {
      UserCredential cred;
      if (kIsWeb) {
        cred = await _auth.signInWithPopup(GoogleAuthProvider());
      } else {
        final googleUser = await GoogleSignIn().signIn();
        if (googleUser == null) return false;
        final googleAuth = await googleUser.authentication;
        cred = await _auth.signInWithCredential(GoogleAuthProvider.credential(
          accessToken: googleAuth.accessToken,
          idToken: googleAuth.idToken,
        ));
      }
      if (cred.additionalUserInfo?.isNewUser == true) {
        await _createMinimalDriverProfile(cred.user!);
        return true;
      }
      return false;
    } catch (e, s) {
      await LoggerService.error('DriverSocialAuth', 'google_signin_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      rethrow;
    }
  }

  static Future<bool> signInWithApple() async {
    try {
      final apple = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName
        ],
      );
      final cred = await _auth.signInWithCredential(
        OAuthProvider('apple.com').credential(
          idToken: apple.identityToken,
          accessToken: apple.authorizationCode,
        ),
      );
      if (cred.additionalUserInfo?.isNewUser == true) {
        await _createMinimalDriverProfile(cred.user!,
            displayName:
                '${apple.givenName ?? ''} ${apple.familyName ?? ''}'.trim());
        return true;
      }
      return false;
    } catch (e, s) {
      await LoggerService.error('DriverSocialAuth', 'apple_signin_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      rethrow;
    }
  }

  static Future<void> _createMinimalDriverProfile(User user,
      {String? displayName}) async {
    final doc = await _db.collection('drivers').doc(user.uid).get();
    if (doc.exists) return;
    await _db.collection('drivers').doc(user.uid).set({
      'id': user.uid,
      'uid': user.uid,
      'name': displayName ?? user.displayName ?? 'Driver',
      'email': user.email ?? '',
      'phone': user.phoneNumber ?? '',
      'role': 'driver',
      'status': 'pending',
      'account_status': 'pending',
      'verification_status': 'pending',
      'vehicle_type': 'car',
      'vehicle_plate': '',
      'rating': 0.0,
      'total_trips': 0,
      'createdAt': DateTime.now().toIso8601String(),
      'created_at': DateTime.now().toIso8601String(),
    });
    await LoggerService.info('DriverSocialAuth', 'driver_created',
        userId: user.uid,
        appName: 'driver');
  }
}
