import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared/shared.dart';
import '../../services/auth_service.dart';
import '../../services/social_auth_service.dart';
import '../../widgets/glass_card.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _auth = AuthService();

  bool _isLoading = false;
  bool _obscure = true;

  static const _bg = Color(0xFF0A0A0F);
  static const _amber = Color(0xFFF5A623);

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: Colors.red.shade700,
      behavior: SnackBarBehavior.floating,
    ));
  }

  String _friendly(Object e) {
    final s = e.toString();
    if (s.contains('user-not-found') ||
        s.contains('wrong-password') ||
        s.contains('invalid-credential')) {
      return 'Invalid email or password.';
    }
    if (s.contains('invalid-email')) return 'Enter a valid email address.';
    if (s.contains('user-disabled')) return 'This account has been disabled.';
    if (s.contains('too-many-requests')) return 'Too many attempts. Please wait.';
    if (s.contains('network-request-failed')) return 'No internet connection.';
    if (s.contains('cancelled')) return 'Sign-in was cancelled.';
    return 'Sign-in failed. Please try again.';
  }

  Future<void> _emailSignIn() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await _auth.signInWithEmail(_emailCtrl.text.trim(), _passwordCtrl.text);
      if (mounted) context.go('/home');
    } catch (e, s) {
      await LoggerService.error('LoginScreen', 'email_signin_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'customer');
      _showError(_friendly(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleGoogle() async {
    setState(() => _isLoading = true);
    try {
      final cred = await SocialAuthService.signInWithGoogle();
      if (!mounted) return;
      final isNew = await _auth.isNewUser(cred.user!);
      if (mounted) context.go(isNew ? '/register' : '/home');
    } catch (e, s) {
      await LoggerService.error('LoginScreen', 'google_signin_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'customer');
      _showError(_friendly(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleApple() async {
    setState(() => _isLoading = true);
    try {
      final cred = await SocialAuthService.signInWithApple();
      if (!mounted) return;
      final isNew = await _auth.isNewUser(cred.user!);
      if (mounted) context.go(isNew ? '/register' : '/home');
    } catch (e, s) {
      await LoggerService.error('LoginScreen', 'apple_signin_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'customer');
      _showError(_friendly(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(children: [
              // ── Branding ──────────────────────────────────────────
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                    color: _amber,
                    borderRadius: BorderRadius.circular(20)),
                child: const Icon(Icons.directions_car_rounded,
                    color: Colors.black, size: 38),
              ),
              const SizedBox(height: 16),
              Text('RideApp',
                  style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Sign in to continue',
                  style: GoogleFonts.plusJakartaSans(
                      color: Colors.white54, fontSize: 14)),
              const SizedBox(height: 32),

              // ── Social buttons ────────────────────────────────────
              GlassCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  _SocialButton(
                    onPressed: _isLoading ? null : _handleGoogle,
                    icon: const Text('G',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFFEA4335))),
                    label: 'Sign in with Google',
                  ),
                  const SizedBox(height: 10),
                  _SocialButton(
                    onPressed: _isLoading ? null : _handleApple,
                    icon: const Icon(Icons.apple, size: 20,
                        color: Colors.white),
                    label: 'Sign in with Apple',
                  ),

                  // ── Divider ──────────────────────────────────────
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 20),
                    child: Row(children: [
                      const Expanded(child: Divider()),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text('or',
                            style: GoogleFonts.plusJakartaSans(
                                color: Colors.white38, fontSize: 13)),
                      ),
                      const Expanded(child: Divider()),
                    ]),
                  ),

                  // ── Email + Password form ────────────────────────
                  Form(
                    key: _formKey,
                    child: Column(children: [
                      TextFormField(
                        controller: _emailCtrl,
                        autofillHints: const [AutofillHints.email],
                        keyboardType: TextInputType.emailAddress,
                        style: const TextStyle(color: Colors.white),
                        decoration:
                            const InputDecoration(labelText: 'Email Address'),
                        validator: (v) => (v == null || !v.contains('@'))
                            ? 'Enter a valid email'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passwordCtrl,
                        autofillHints: const [AutofillHints.password],
                        obscureText: _obscure,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          suffixIcon: IconButton(
                            icon: Icon(_obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined),
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                          ),
                        ),
                        validator: (v) => (v == null || v.isEmpty)
                            ? 'Enter your password'
                            : null,
                        onFieldSubmitted: (_) => _emailSignIn(),
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _emailSignIn,
                          style: ElevatedButton.styleFrom(
                              backgroundColor: _amber,
                              foregroundColor: Colors.black,
                              shape: const StadiumBorder()),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.black))
                              : Text('Sign In',
                                  style: GoogleFonts.plusJakartaSans(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16)),
                        ),
                      ),
                    ]),
                  ),
                ]),
              ),

              const SizedBox(height: 20),
              TextButton(
                onPressed: _isLoading ? null : () => context.go('/register'),
                child: Text("Don't have an account? Sign Up",
                    style: GoogleFonts.plusJakartaSans(
                        color: _amber, fontSize: 14)),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

// ── Internal helper widget ─────────────────────────────────────────────────────
class _SocialButton extends StatelessWidget {
  final VoidCallback? onPressed;
  final Widget icon;
  final String label;
  const _SocialButton(
      {required this.onPressed, required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: icon,
        label: Text(label,
            style: GoogleFonts.plusJakartaSans(
                fontSize: 14, fontWeight: FontWeight.w600)),
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.white,
          side: const BorderSide(color: Colors.white24),
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}
