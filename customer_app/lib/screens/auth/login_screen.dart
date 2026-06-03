import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/auth_service.dart';
import '../../services/social_auth_service.dart';
import '../../widgets/social_sign_in_buttons.dart';

enum _LoginMode { phone, email }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _authService = AuthService();

  bool _isLoading = false;
  bool _otpSent = false;
  bool _obscurePassword = true;
  _LoginMode _loginMode = _LoginMode.phone;

  int _otpAttempts = 0;
  static const _maxOtpAttempts = 5;

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _setLoginMode(_LoginMode mode) {
    if (_loginMode == mode || _isLoading) return;
    setState(() {
      _loginMode = mode;
      _otpSent = false;
      _otpController.clear();
      _otpAttempts = 0;
    });
  }

  Future<void> _handleSocialSignIn(Future<bool> Function() signIn) async {
    try {
      final signedIn = await signIn();
      if (mounted && signedIn) context.go('/home');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign-in failed. Please try again.')),
        );
      }
    }
  }

  String? _normalizedNigerianPhone(String value) {
    final phone = value.trim().replaceAll(RegExp(r'[\s()-]'), '');
    if (RegExp(r'^\+234[0-9]{10}$').hasMatch(phone)) return phone;
    if (RegExp(r'^0[0-9]{10}$').hasMatch(phone)) {
      return '+234${phone.substring(1)}';
    }
    if (RegExp(r'^[0-9]{10}$').hasMatch(phone)) return '+234$phone';
    return null;
  }

  bool _isValidEmail(String value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim());

  Future<void> _sendOTP() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final phone = _normalizedNigerianPhone(_phoneController.text)!;
    await _authService.sendOTP(
      phoneNumber: phone,
      onCodeSent: (_) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _otpSent = true;
            _otpAttempts = 0;
          });
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('OTP sent to your phone')),
        );
      },
      onError: (error) {
        if (mounted) setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      },
    );
  }

  Future<void> _verifyOTP() async {
    if (_otpAttempts >= _maxOtpAttempts) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Too many attempts. Please request a new OTP.')),
      );
      setState(() {
        _otpSent = false;
        _otpAttempts = 0;
      });
      return;
    }
    if (!RegExp(r'^[0-9]{6}$').hasMatch(_otpController.text.trim())) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter 6-digit OTP')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _otpAttempts++;
    });
    try {
      final credential =
          await _authService.verifyOTP(_otpController.text.trim());
      if (credential?.user != null) {
        final userProfile =
            await _authService.getUserProfile(credential!.user!.uid);
        if (!mounted) return;
        context.go(userProfile == null ? '/register' : '/home');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
        );
      }
    }
  }

  Future<void> _signInWithEmail() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );
      if (mounted) context.go('/home');
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      final message = switch (e.code) {
        'user-not-found' ||
        'wrong-password' ||
        'invalid-credential' =>
          'Invalid email or password.',
        'invalid-email' => 'Enter a valid email address.',
        'user-disabled' => 'This account has been disabled.',
        _ => e.message ?? 'Sign in failed. Please try again.',
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign in failed. Please try again.')),
        );
      }
    }
  }

  Future<void> _sendPasswordReset() async {
    final email = _emailController.text.trim();
    if (!_isValidEmail(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter your email address first.')),
      );
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password reset email sent.')),
      );
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message ?? 'Could not send reset email.')),
      );
    }
  }

  Widget _modeTabs() {
    final phoneActive = _loginMode == _LoginMode.phone;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(children: [
        Expanded(child: _modeButton('Phone', _LoginMode.phone, phoneActive)),
        Expanded(child: _modeButton('Email', _LoginMode.email, !phoneActive)),
      ]),
    );
  }

  Widget _modeButton(String label, _LoginMode mode, bool active) => InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _setLoginMode(mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? const Color(0xFFF5A623) : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(label,
              style: TextStyle(
                  color: active ? Colors.white : Colors.grey,
                  fontWeight: FontWeight.w700)),
        ),
      );

  Widget _phoneFields() {
    if (!_otpSent) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextFormField(
          controller: _phoneController,
          restorationId: 'customer_login_phone',
          autofillHints: const [AutofillHints.telephoneNumber],
          keyboardType: TextInputType.phone,
          maxLength: 11,
          decoration: const InputDecoration(
            labelText: 'Phone Number',
            prefixText: '+234 ',
            hintText: '8012345678',
            counterText: '',
          ),
          validator: (v) {
            if (_loginMode != _LoginMode.phone) return null;
            if (v == null || v.trim().isEmpty) return 'Enter your phone number';
            if (_normalizedNigerianPhone(v) == null) {
              return 'Enter a valid Nigerian phone number';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        ElevatedButton(
          onPressed: _isLoading ? null : _sendOTP,
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Continue'),
        ),
      ]);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextFormField(
        controller: _otpController,
        restorationId: 'customer_login_otp',
        autofillHints: const [AutofillHints.oneTimeCode],
        keyboardType: TextInputType.number,
        maxLength: 6,
        decoration: const InputDecoration(
          labelText: 'Enter OTP',
          hintText: '123456',
          counterText: '',
        ),
      ),
      const SizedBox(height: 8),
      if (_otpAttempts > 0)
        Text('${_maxOtpAttempts - _otpAttempts} attempts remaining',
            style: const TextStyle(color: Colors.orange, fontSize: 12)),
      const SizedBox(height: 8),
      ElevatedButton(
        onPressed: _isLoading ? null : _verifyOTP,
        child: _isLoading
            ? const SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2))
            : const Text('Verify OTP'),
      ),
      TextButton(
        onPressed: () => setState(() {
          _otpSent = false;
          _otpController.clear();
          _otpAttempts = 0;
        }),
        child: const Text('Change phone number'),
      ),
    ]);
  }

  Widget _emailFields() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextFormField(
          controller: _emailController,
          restorationId: 'customer_login_email',
          autofillHints: const [AutofillHints.email],
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Email Address'),
          validator: (v) {
            if (_loginMode != _LoginMode.email) return null;
            if (v == null || v.trim().isEmpty) {
              return 'Enter your email address';
            }
            if (!_isValidEmail(v)) return 'Enter a valid email address';
            return null;
          },
        ),
        const SizedBox(height: 14),
        TextFormField(
          controller: _passwordController,
          restorationId: 'customer_login_password',
          autofillHints: const [AutofillHints.password],
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _signInWithEmail(),
          decoration: InputDecoration(
            labelText: 'Password',
            suffixIcon: IconButton(
              tooltip: _obscurePassword ? 'Show password' : 'Hide password',
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
              icon: Icon(_obscurePassword
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined),
            ),
          ),
          validator: (v) {
            if (_loginMode != _LoginMode.email) return null;
            if (v == null || v.isEmpty) return 'Enter your password';
            if (v.length < 8) return 'Use at least 8 characters';
            return null;
          },
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: _isLoading ? null : _sendPasswordReset,
            child: const Text('Forgot password?'),
          ),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _isLoading ? null : _signInWithEmail,
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Text('Sign In'),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 48),
              const Text('Welcome back',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              const Text('Choose how you want to sign in',
                  style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 28),
              _modeTabs(),
              const SizedBox(height: 24),
              if (_loginMode == _LoginMode.phone)
                _phoneFields()
              else
                _emailFields(),
              const SizedBox(height: 24),
              SocialSignInButtons(
                onGoogle: () =>
                    _handleSocialSignIn(SocialAuthService.signInWithGoogle),
                onApple: () =>
                    _handleSocialSignIn(SocialAuthService.signInWithApple),
              ),
              const SizedBox(height: 16),
              Center(
                child: TextButton(
                  onPressed: () => context.go('/register'),
                  child: const Text("Don't have an account? Register"),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
