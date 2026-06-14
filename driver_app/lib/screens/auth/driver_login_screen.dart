import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/app_back_button.dart';
import '../../services/driver_auth_service.dart';
import '../../services/driver_notification_service.dart';
import '../../services/driver_social_auth_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/social_sign_in_buttons.dart';

class DriverLoginScreen extends StatefulWidget {
  const DriverLoginScreen({super.key});
  @override
  State<DriverLoginScreen> createState() => _DriverLoginScreenState();
}

enum _LoginMode { phone, email }

class _DriverLoginScreenState extends State<DriverLoginScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _auth = DriverAuthService();

  bool _isLoading = false;
  bool _otpSent = false;
  bool _obscurePassword = true;
  _LoginMode _loginMode = _LoginMode.phone;

  // Client-side OTP attempt guard.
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
      await signIn();
      final user = _auth.currentUser;
      if (!mounted || user == null) return;
      await _routeAfterAuth(user.uid);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign-in failed. Please try again.')),
        );
      }
    }
  }

  Future<void> _routeAfterAuth(String uid) async {
    final profile = await _auth.getDriverProfile(uid);
    if (!mounted) return;
    if (profile == null) {
      context.go('/register');
      return;
    }

    final hasDocuments = await _auth.hasSubmittedRequiredDocuments(uid);
    if (!mounted) return;
    if (!hasDocuments) {
      context.go('/upload-docs');
      return;
    }

    final verificationStatus = await _auth.getVerificationStatus(uid);
    if (!mounted) return;
    if (verificationStatus != 'approved') {
      context.go('/pending');
      return;
    }

    await DriverNotificationService.init();
    if (mounted) context.go('/home');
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
    final phone = _normalizedNigerianPhone(_phoneController.text)!;

    setState(() => _isLoading = true);
    await _auth.sendOTP(
      phoneNumber: phone,
      onCodeSent: (_) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _otpSent = true;
            _otpAttempts = 0;
          });
        }
      },
      onError: (e) {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e)),
          );
        }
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
    final otp = _otpController.text.trim();
    if (!RegExp(r'^[0-9]{6}$').hasMatch(otp)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter the 6-digit OTP')),
      );
      return;
    }

    setState(() {
      _isLoading = true;
      _otpAttempts++;
    });
    try {
      final credential = await _auth.verifyOTP(otp);
      if (credential?.user != null) {
        await _routeAfterAuth(credential!.user!.uid);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        // Show sanitised message — raw Firebase codes must not reach the UI.
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Invalid OTP. Please try again.')),
        );
      }
    }
  }

  Future<void> _signInWithEmail() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    try {
      setState(() => _isLoading = true);

      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final user = credential.user;
      if (user == null) {
        throw FirebaseAuthException(
          code: "invalid-credential",
          message: "Invalid email or password",
        );
      }

      final driverDoc = await FirebaseFirestore.instance
          .collection("drivers")
          .doc(user.uid)
          .get();

      if (!driverDoc.exists) {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("No driver account found for this email"),
            ),
          );
        }
        return;
      }

      final data = driverDoc.data()!;
      final verificationStatus =
          data["verification_status"] as String? ?? "pending";
      final accountStatus = data["account_status"] as String? ?? "pending";

      if (!mounted) {
        return;
      }

      if (verificationStatus == "approved" && accountStatus == "active") {
        await DriverNotificationService.init();
        if (!mounted) {
          return;
        }
        context.go("/home");
      } else {
        context.go("/pending");
      }
    } on FirebaseAuthException catch (e) {
      String message = "Login failed";
      if (e.code == "user-not-found") {
        message = "No account found with this email";
      }
      if (e.code == "wrong-password") {
        message = "Incorrect password";
      }
      if (e.code == "invalid-email") {
        message = "Invalid email address";
      }
      if (e.code == "too-many-requests") {
        message = "Too many attempts. Try again later";
      }
      if (e.code == "invalid-credential") {
        message = "Invalid email or password";
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: const Color(0xFFFF3B30),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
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
    final activePhone = _loginMode == _LoginMode.phone;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFF2D2D3D), width: 0.5),
      ),
      child: Row(children: [
        Expanded(child: _modeButton('Phone', _LoginMode.phone, activePhone)),
        Expanded(child: _modeButton('Email', _LoginMode.email, !activePhone)),
      ]),
    );
  }

  Widget _modeButton(String label, _LoginMode mode, bool active) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _setLoginMode(mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? const Color(0xFF6C63FF) : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              color: active ? Colors.white : const Color(0xFF888888),
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
            ),
          ),
        ),
      ),
    );
  }

  Widget _phoneLoginFields() {
    if (!_otpSent) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextFormField(
          controller: _phoneController,
          restorationId: 'driver_login_phone',
          autofillHints: const [AutofillHints.telephoneNumber],
          keyboardType: TextInputType.phone,
          maxLength: 11,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _sendOTP(),
          decoration: const InputDecoration(
            labelText: 'Phone Number',
            prefixText: '+234 ',
            hintText: '8012345678',
            counterText: '',
          ),
          validator: (v) {
            if (_loginMode != _LoginMode.phone) return null;
            if (v == null || v.trim().isEmpty) {
              return 'Enter your phone number';
            }
            if (_normalizedNigerianPhone(v) == null) {
              return 'Enter a valid Nigerian phone number';
            }
            return null;
          },
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _sendOTP,
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Text('Continue',
                    style:
                        TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
          ),
        ),
      ]);
    }

    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('OTP sent to +234 ${_phoneController.text.trim()}',
          style: const TextStyle(color: Color(0xFF3ECF8E), fontSize: 13)),
      const SizedBox(height: 16),
      TextFormField(
        controller: _otpController,
        restorationId: 'driver_login_otp',
        autofillHints: const [AutofillHints.oneTimeCode],
        keyboardType: TextInputType.number,
        maxLength: 6,
        style: const TextStyle(fontSize: 24, letterSpacing: 8),
        textAlign: TextAlign.center,
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => _verifyOTP(),
        decoration:
            const InputDecoration(labelText: 'Enter OTP', counterText: ''),
      ),
      if (_otpAttempts > 0) ...[
        const SizedBox(height: 4),
        Text('${_maxOtpAttempts - _otpAttempts} attempts remaining',
            style: const TextStyle(color: Colors.orange, fontSize: 12)),
      ],
      const SizedBox(height: 20),
      SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: _isLoading ? null : _verifyOTP,
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.white))
              : const Text('Verify OTP',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      ),
      const SizedBox(height: 12),
      Center(
        child: TextButton(
          onPressed: () => setState(() {
            _otpSent = false;
            _otpController.clear();
            _otpAttempts = 0;
          }),
          child: const Text('Change phone number'),
        ),
      ),
    ]);
  }

  Widget _emailLoginFields() {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      TextFormField(
        controller: _emailController,
        restorationId: 'driver_login_email',
        autofillHints: const [AutofillHints.email],
        keyboardType: TextInputType.emailAddress,
        textInputAction: TextInputAction.next,
        decoration: const InputDecoration(labelText: 'Email Address'),
        validator: (v) {
          if (_loginMode != _LoginMode.email) return null;
          if (v == null || v.trim().isEmpty) return 'Enter your email address';
          if (!_isValidEmail(v)) return 'Enter a valid email address';
          return null;
        },
      ),
      const SizedBox(height: 14),
      TextFormField(
        controller: _passwordController,
        restorationId: 'driver_login_password',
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
      SizedBox(
        width: double.infinity,
        height: 52,
        child: ElevatedButton(
          onPressed: _isLoading ? null : _signInWithEmail,
          child: _isLoading
              ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: Colors.black))
              : const Text('Login',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
        ),
      ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {},
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusScope.of(context).unfocus(),
          child: responsiveBody(
            SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    const AppBackButton(),
                    const SizedBox(height: 16),
                    Row(children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: const Color(0xFF6C63FF),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(Icons.directions_car,
                            color: Colors.white),
                      ),
                      const SizedBox(width: 12),
                      const Text('Driver Portal',
                          style: TextStyle(
                              fontSize: 20, fontWeight: FontWeight.bold)),
                    ]),
                    const SizedBox(height: 40),
                    const Text('Welcome back',
                        style: TextStyle(
                            fontSize: 26, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text('Sign in to start accepting rides',
                        style: TextStyle(color: Color(0xFF888888))),
                    const SizedBox(height: 28),
                    _modeTabs(),
                    const SizedBox(height: 24),
                    if (_loginMode == _LoginMode.phone)
                      _phoneLoginFields()
                    else
                      _emailLoginFields(),
                    const SizedBox(height: 24),
                    SocialSignInButtons(
                      onGoogle: () => _handleSocialSignIn(
                          DriverSocialAuthService.signInWithGoogle),
                      onApple: () => _handleSocialSignIn(
                          DriverSocialAuthService.signInWithApple),
                    ),
                    const SizedBox(height: 24),
                    Center(
                      child: TextButton(
                        onPressed: () => context.go('/register'),
                        child: const Text("New driver? Register here"),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
