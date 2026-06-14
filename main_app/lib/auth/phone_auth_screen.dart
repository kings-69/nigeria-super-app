import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../shared/app_colors.dart';
import '../shared/logger_service.dart';
import '../widgets/app_back_button.dart';

class PhoneAuthScreen extends StatefulWidget {
  final String role;
  final String mode; // 'signup' or 'login'
  const PhoneAuthScreen({super.key, required this.role, required this.mode});
  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final _phoneCtrl = TextEditingController();
  final _otpCtrl = TextEditingController();
  bool _otpSent = false;
  bool _isLoading = false;
  String? _verificationId;
  int _resendSeconds = 0;
  Timer? _timer;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _timer?.cancel();
    super.dispose();
  }

  void _startResendTimer() {
    _resendSeconds = 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _resendSeconds--);
      if (_resendSeconds <= 0) t.cancel();
    });
  }

  Future<void> _sendOTP() async {
    if (_phoneCtrl.text.trim().length < 10) return;

    // TODO: REMOVE BEFORE LAUNCH — dev bypass skips Firebase OTP verification.
    if (_phoneCtrl.text.trim() == '0000000000') {
      if (widget.mode == 'login') {
        context.go('/customer-home'); // default to customer for login bypass
      } else {
        // signup bypass — go to correct home based on role
        if (widget.role == 'driver') {
          context.go('/driver-home');
        } else {
          context.go('/customer-home');
        }
      }
      return;
    }

    setState(() => _isLoading = true);
    try {
      await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: '+234${_phoneCtrl.text.trim()}',
        verificationCompleted: (credential) async {
          await FirebaseAuth.instance.signInWithCredential(credential);
          if (mounted) _onAuthSuccess();
        },
        verificationFailed: (e) {
          LoggerService.error('PhoneAuth', 'otp_send_failed',
              errorMessage: e.message,
              appName: 'main');
          if (mounted) {
            setState(() => _isLoading = false);
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(e.message ?? 'Verification failed')));
          }
        },
        codeSent: (verificationId, _) {
          _verificationId = verificationId;
          if (mounted) {
            setState(() {
              _isLoading = false;
              _otpSent = true;
            });
          }
          _startResendTimer();
        },
        codeAutoRetrievalTimeout: (verificationId) =>
            _verificationId = verificationId,
        timeout: const Duration(seconds: 60),
      );
    } catch (e, s) {
      await LoggerService.error('PhoneAuth', 'send_otp_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'main');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _verifyOTP() async {
    if (_otpCtrl.text.trim().length != 6 || _verificationId == null) return;
    setState(() => _isLoading = true);
    try {
      final credential = PhoneAuthProvider.credential(
        verificationId: _verificationId!,
        smsCode: _otpCtrl.text.trim(),
      );
      final result =
          await FirebaseAuth.instance.signInWithCredential(credential);
      if (!mounted) return;
      await LoggerService.info('PhoneAuth', 'login', userId: result.user?.uid,
          appName: 'main');
      _onAuthSuccess();
    } catch (e, s) {
      await LoggerService.error('PhoneAuth', 'verify_otp_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'main');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Invalid OTP. Try again.')));
      }
    }
  }

  void _onAuthSuccess() {
    if (widget.mode == 'login') {
      context.go('/role-home');
    } else {
      context.go(
          '/profile-setup?role=${widget.role}&phone=${Uri.encodeComponent('+234${_phoneCtrl.text.trim()}')}');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
          backgroundColor: AppColors.background,
          leading: const AppBackButton(fallbackRoute: '/category'),
          title: const Text('Phone Verification')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_otpSent ? 'Enter the OTP' : 'Enter your phone number',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                      _otpSent
                          ? 'We sent a 6-digit code to +234 ${_phoneCtrl.text.trim()}'
                          : 'We\'ll send you a verification code',
                      style: const TextStyle(
                          color: AppColors.textSecondary, fontSize: 14)),
                  const SizedBox(height: 32),
                  if (!_otpSent) ...[
                    TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        prefixText: '🇳🇬 +234 ',
                        hintText: '8012345678',
                      ),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _sendOTP,
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('Send OTP'),
                    ),
                  ] else ...[
                    TextFormField(
                      controller: _otpCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 6,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white, fontSize: 24, letterSpacing: 8),
                      decoration: const InputDecoration(
                          labelText: 'Enter OTP', counterText: ''),
                      onFieldSubmitted: (_) => _verifyOTP(),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _verifyOTP,
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('Verify OTP'),
                    ),
                    const SizedBox(height: 16),
                    Center(
                      child: _resendSeconds > 0
                          ? Text('Resend OTP in ${_resendSeconds}s',
                              style: const TextStyle(
                                  color: AppColors.textSecondary, fontSize: 13))
                          : TextButton(
                              onPressed: _sendOTP,
                              child: const Text('Resend OTP',
                                  style: TextStyle(color: AppColors.primary)),
                            ),
                    ),
                    TextButton(
                      onPressed: () => setState(() {
                        _otpSent = false;
                        _otpCtrl.clear();
                      }),
                      child: const Text('Change phone number',
                          style: TextStyle(color: AppColors.textSecondary)),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
