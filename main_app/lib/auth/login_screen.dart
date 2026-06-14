import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../shared/app_colors.dart';
import '../shared/logger_service.dart';
import '../widgets/app_back_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  bool _isLoading = false;

  Future<void> _googleLogin() async {
    setState(() => _isLoading = true);
    try {
      final googleUser = await GoogleSignIn().signIn();
      if (googleUser == null) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }
      final googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );
      final result =
          await FirebaseAuth.instance.signInWithCredential(credential);
      if (!mounted) return;
      await LoggerService.info('Login', 'google_login',
          userId: result.user?.uid,
          appName: 'main');
      await _routeByRole(result.user!.uid);
    } catch (e, s) {
      await LoggerService.error('Login', 'google_login_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'main');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Sign in failed. Please try again.')));
      }
    }
  }

  Future<void> _routeByRole(String uid) async {
    try {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (!mounted) return;
      if (!doc.exists) {
        context.go('/profile-setup?role=customer');
        return;
      }
      final data = doc.data()!;
      final status = data['accountStatus'] as String? ?? 'active';
      if (status == 'banned') {
        context.go(
            '/banned?reason=${Uri.encodeComponent(data['banReason'] ?? 'Violation of terms')}');
        return;
      }
      final role = data['role'] as String? ?? 'customer';
      if (role == 'driver') {
        final driverDoc = await FirebaseFirestore.instance
            .collection('drivers')
            .doc(uid)
            .get();
        if (!mounted) return;
        final driverStatus =
            driverDoc.data()?['status'] as String? ?? 'pending';
        if (driverStatus == 'pending') {
          context.go('/pending-approval');
          return;
        }
        if (driverStatus == 'rejected') {
          context.go('/banned?reason=Driver application rejected');
          return;
        }
        context.go('/driver-home');
      } else {
        context.go('/customer-home');
      }
    } catch (e, s) {
      await LoggerService.error('Login', 'route_by_role_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'main');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Something went wrong. Please try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
          backgroundColor: AppColors.background,
          leading: const AppBackButton(fallbackRoute: '/category')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Welcome back',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 26,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  const Text('Sign in to continue',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 14)),
                  const SizedBox(height: 40),
                  OutlinedButton(
                    onPressed: _isLoading ? null : _googleLogin,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: AppColors.border),
                      minimumSize: const Size(double.infinity, 52),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                                Text('G',
                                    style: TextStyle(
                                        color: Colors.red,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16)),
                                SizedBox(width: 12),
                                Text('Continue with Google',
                                    style: TextStyle(
                                        color: Colors.white, fontSize: 15)),
                              ]),
                  ),
                  const SizedBox(height: 16),
                  const Row(children: [
                    Expanded(child: Divider(color: AppColors.border)),
                    Padding(
                        padding: EdgeInsets.symmetric(horizontal: 12),
                        child: Text('or',
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 13))),
                    Expanded(child: Divider(color: AppColors.border)),
                  ]),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () =>
                        context.go('/phone-auth?role=any&mode=login'),
                    child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.phone_outlined, size: 18),
                          SizedBox(width: 10),
                          Text('Continue with Phone Number',
                              style: TextStyle(fontSize: 15)),
                        ]),
                  ),
                  const Spacer(),
                  Center(
                    child: TextButton(
                      onPressed: () => context.go('/category'),
                      child: const Text("Don't have an account? Sign up",
                          style: TextStyle(
                              color: AppColors.primary, fontSize: 14)),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
