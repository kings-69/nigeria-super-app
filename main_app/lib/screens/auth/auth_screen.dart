import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_back_button.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/skeletons.dart';
import '../legal/privacy_screen.dart';
import '../legal/terms_screen.dart';
import '../success_screen.dart';
import 'email_auth_screen.dart';
import 'phone_auth_screen.dart';

class AuthScreen extends StatefulWidget {
  final String role;
  const AuthScreen({super.key, required this.role});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _showSkeleton = true;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _showSkeleton = false);
    });
  }

  Color get accent => widget.role == 'driver' ? AppTheme.green : AppTheme.amber;
  String get title =>
      widget.role == 'driver' ? 'Join as a Driver' : 'Join as a Rider';
  Future<void> _google(BuildContext context) async {
    try {
      final account = await GoogleSignIn().signIn();
      if (account == null) return;
      final auth = await account.authentication;
      final cred = GoogleAuthProvider.credential(
          accessToken: auth.accessToken, idToken: auth.idToken);
      final result = await FirebaseAuth.instance.signInWithCredential(cred);
      final user = result.user;
      if (user == null) return;
      final name = user.displayName ?? 'RideApp User';
      final collection = widget.role == 'driver' ? 'drivers' : 'users';
      await FirebaseFirestore.instance
          .collection(collection)
          .doc(user.uid)
          .set({
        'uid': user.uid,
        'name': name,
        'email': user.email,
        'role': widget.role == 'driver' ? 'driver' : 'customer',
        'status': 'pending',
        'account_status': 'pending',
        if (widget.role == 'driver') 'verification_status': 'pending',
        'createdAt': DateTime.now().toIso8601String(),
        if (widget.role == 'customer') 'wallet_balance': 0
      }, SetOptions(merge: true));
      if (context.mounted) {
        Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
                builder: (_) => SuccessScreen(role: widget.role, name: name)),
            (_) => false);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Google sign-in failed: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) => _showSkeleton
      ? const Scaffold(body: AuthScreenSkeleton())
      : Scaffold(
          body: SafeArea(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const AppBackButton(),
                        const SizedBox(height: 16),
                        Text(title,
                            style: GoogleFonts.plusJakartaSans(
                                color: Colors.white,
                                fontSize: 30,
                                fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Text('Sign up or log in to continue',
                            style: GoogleFonts.plusJakartaSans(
                                color: Colors.white.withValues(alpha: 0.55),
                                fontSize: 14)),
                        const SizedBox(height: 32),
                        _Option(
                            label: 'Continue with Google',
                            icon: Icons.account_circle,
                            onTap: () => _google(context)),
                        const SizedBox(height: 12),
                        _Option(
                            label: 'Continue with Apple',
                            icon: Icons.apple,
                            onTap: () => ScaffoldMessenger.of(context)
                                .showSnackBar(const SnackBar(
                                    content:
                                        Text('Apple Sign In coming soon')))),
                        const SizedBox(height: 24),
                        Row(children: [
                          Expanded(
                              child: Divider(
                                  color: Colors.white.withValues(alpha: 0.15))),
                          Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              child: Text('or',
                                  style: GoogleFonts.plusJakartaSans(
                                      color: Colors.white
                                          .withValues(alpha: 0.55)))),
                          Expanded(
                              child: Divider(
                                  color: Colors.white.withValues(alpha: 0.15)))
                        ]),
                        const SizedBox(height: 24),
                        SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: ElevatedButton.icon(
                                onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => PhoneAuthScreen(
                                            role: widget.role))),
                                style: ElevatedButton.styleFrom(
                                    backgroundColor: accent,
                                    foregroundColor: Colors.black,
                                    shape: const StadiumBorder()),
                                icon: const Icon(Icons.phone_rounded),
                                label: Text('Continue with Phone Number',
                                    style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w800)))),
                        const SizedBox(height: 12),
                        SizedBox(
                            width: double.infinity,
                            height: 54,
                            child: OutlinedButton.icon(
                                onPressed: () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) => EmailAuthScreen(
                                            role: widget.role))),
                                style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: BorderSide(color: accent),
                                    shape: const StadiumBorder()),
                                icon: const Icon(Icons.email_outlined),
                                label: Text('Continue with Email',
                                    style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w800)))),
                        const SizedBox(height: 28),
                        Center(
                            child: Wrap(
                                alignment: WrapAlignment.center,
                                children: [
                              Text('By continuing you agree to our ',
                                  style: GoogleFonts.plusJakartaSans(
                                      color:
                                          Colors.white.withValues(alpha: 0.55),
                                      fontSize: 11)),
                              GestureDetector(
                                  onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) => const TermsScreen())),
                                  child: Text('Terms of Use',
                                      style: GoogleFonts.plusJakartaSans(
                                          color: accent,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800))),
                              Text(' and ',
                                  style: GoogleFonts.plusJakartaSans(
                                      color:
                                          Colors.white.withValues(alpha: 0.55),
                                      fontSize: 11)),
                              GestureDetector(
                                  onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              const PrivacyScreen())),
                                  child: Text('Privacy Policy',
                                      style: GoogleFonts.plusJakartaSans(
                                          color: accent,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800)))
                            ])),
                      ]))));
}

class _Option extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const _Option({required this.label, required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
      onTap: onTap,
      child: GlassCard(
          borderRadius: 50,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: Colors.white),
            const SizedBox(width: 10),
            Text(label,
                style: GoogleFonts.plusJakartaSans(
                    color: Colors.white, fontWeight: FontWeight.w800))
          ])));
}
