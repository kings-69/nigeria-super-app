import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared/shared.dart';
import '../../services/auth_service.dart';
import '../../services/social_auth_service.dart';
import '../../widgets/glass_card.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _auth = AuthService();

  bool _isLoading = false;
  bool _obscurePass = true;
  bool _obscureConfirm = true;

  static const _bg = Color(0xFF0A0A0F);
  static const _amber = Color(0xFFF5A623);

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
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
    if (s.contains('email-already-in-use')) {
      return 'An account already exists with this email.';
    }
    if (s.contains('invalid-email')) return 'Enter a valid email address.';
    if (s.contains('weak-password')) return 'Password is too weak.';
    if (s.contains('network-request-failed')) return 'No internet connection.';
    if (s.contains('cancelled')) return 'Sign-in was cancelled.';
    return 'Something went wrong. Please try again.';
  }

  Future<void> _emailSignUp() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await _auth.signUpWithEmail(
        _emailCtrl.text.trim(),
        _passwordCtrl.text,
        _nameCtrl.text.trim(),
      );
      if (mounted) context.go('/home');
    } catch (e, s) {
      await LoggerService.error('RegisterScreen', 'email_signup_failed',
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
      if (isNew) {
        final name = await _showNameDialog();
        if (!mounted) return;
        if (name == null || name.trim().isEmpty) {
          await _auth.signOut();
          return;
        }
        await _auth.writeProfile(cred.user!.uid,
            name: name.trim(), email: cred.user!.email ?? '');
      }
      if (mounted) context.go('/home');
    } catch (e, s) {
      await LoggerService.error('RegisterScreen', 'google_signup_failed',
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
      if (isNew) {
        final name = await _showNameDialog();
        if (!mounted) return;
        if (name == null || name.trim().isEmpty) {
          await _auth.signOut();
          return;
        }
        await _auth.writeProfile(cred.user!.uid,
            name: name.trim(), email: cred.user!.email ?? '');
      }
      if (mounted) context.go('/home');
    } catch (e, s) {
      await LoggerService.error('RegisterScreen', 'apple_signup_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'customer');
      _showError(_friendly(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<String?> _showNameDialog() async {
    final ctrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF111118),
        title: Text('What\'s your name?',
            style: GoogleFonts.plusJakartaSans(color: Colors.white)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'Full name'),
          textCapitalization: TextCapitalization.words,
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel',
                  style: TextStyle(color: Colors.white54))),
          TextButton(
              onPressed: () => Navigator.pop(ctx, ctrl.text),
              child: Text('Continue',
                  style: TextStyle(
                      color: _amber, fontWeight: FontWeight.w700))),
        ],
      ),
    );
    ctrl.dispose();
    return result;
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
              // ── Heading ────────────────────────────────────────────
              Text('Create Account',
                  style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Join RideApp today',
                  style: GoogleFonts.plusJakartaSans(
                      color: Colors.white54, fontSize: 14)),
              const SizedBox(height: 28),

              GlassCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(20),
                child: Column(children: [
                  // ── Social buttons ──────────────────────────────
                  _SocialButton(
                    onPressed: _isLoading ? null : _handleGoogle,
                    icon: const Text('G',
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFFEA4335))),
                    label: 'Sign up with Google',
                  ),
                  const SizedBox(height: 10),
                  _SocialButton(
                    onPressed: _isLoading ? null : _handleApple,
                    icon: const Icon(Icons.apple, size: 20,
                        color: Colors.white),
                    label: 'Sign up with Apple',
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

                  // ── Email registration form ──────────────────────
                  Form(
                    key: _formKey,
                    child: Column(children: [
                      TextFormField(
                        controller: _nameCtrl,
                        autofillHints: const [AutofillHints.name],
                        style: const TextStyle(color: Colors.white),
                        decoration:
                            const InputDecoration(labelText: 'Full Name'),
                        textCapitalization: TextCapitalization.words,
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Enter your name'
                            : null,
                      ),
                      const SizedBox(height: 14),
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
                        autofillHints: const [AutofillHints.newPassword],
                        obscureText: _obscurePass,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Password',
                          suffixIcon: IconButton(
                            icon: Icon(_obscurePass
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined),
                            onPressed: () =>
                                setState(() => _obscurePass = !_obscurePass),
                          ),
                        ),
                        validator: (v) => (v == null || v.length < 8)
                            ? 'Use at least 8 characters'
                            : null,
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _confirmCtrl,
                        autofillHints: const [AutofillHints.newPassword],
                        obscureText: _obscureConfirm,
                        style: const TextStyle(color: Colors.white),
                        decoration: InputDecoration(
                          labelText: 'Confirm Password',
                          suffixIcon: IconButton(
                            icon: Icon(_obscureConfirm
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined),
                            onPressed: () => setState(
                                () => _obscureConfirm = !_obscureConfirm),
                          ),
                        ),
                        validator: (v) => v != _passwordCtrl.text
                            ? 'Passwords do not match'
                            : null,
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _isLoading ? null : _emailSignUp,
                          style: ElevatedButton.styleFrom(
                              backgroundColor: _amber,
                              foregroundColor: Colors.black,
                              shape: const StadiumBorder()),
                          child: _isLoading
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.black))
                              : Text('Create Account',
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
                onPressed: _isLoading ? null : () => context.go('/login'),
                child: Text('Already have an account? Sign In',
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
