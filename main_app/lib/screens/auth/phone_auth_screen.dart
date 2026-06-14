import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_back_button.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/skeletons.dart';
import '../success_screen.dart';

class PhoneAuthScreen extends StatefulWidget {
  final String role;
  const PhoneAuthScreen({super.key, required this.role});
  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final _phone = TextEditingController();
  final _name = TextEditingController();
  final _otp = List.generate(6, (_) => TextEditingController());
  final _nodes = List.generate(6, (_) => FocusNode());
  String? _verificationId;
  int _step = 0;
  int _resend = 60;
  Timer? _timer;
  bool _loading = false;
  bool _showSkeleton = true;
  Color get accent => widget.role == 'driver' ? AppTheme.green : AppTheme.amber;
  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) setState(() => _showSkeleton = false);
    });
  }

  @override
  void dispose() {
    _phone.dispose();
    _name.dispose();
    for (final c in _otp) {
      c.dispose();
    }
    for (final n in _nodes) {
      n.dispose();
    }
    _timer?.cancel();
    super.dispose();
  }

  String get _fullPhone => '+234${_phone.text.trim()}';
  void _startTimer() {
    _timer?.cancel();
    setState(() => _resend = 60);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_resend <= 0) {
        t.cancel();
      } else if (mounted) {
        setState(() => _resend--);
      }
    });
  }

  Future<void> _send() async {
    if (_name.text.trim().isEmpty || _phone.text.trim().length != 10) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Enter your name and 10 digit phone number')));
      return;
    }
    setState(() => _loading = true);
    await FirebaseAuth.instance.verifyPhoneNumber(
        phoneNumber: _fullPhone,
        verificationCompleted: (cred) async {
          await _signIn(cred);
        },
        verificationFailed: (e) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text(e.message ?? 'OTP failed')));
          }
        },
        codeSent: (id, _) {
          setState(() {
            _verificationId = id;
            _step = 1;
            _loading = false;
          });
          _startTimer();
        },
        codeAutoRetrievalTimeout: (id) => _verificationId = id);
  }

  Future<void> _verify() async {
    final code = _otp.map((c) => c.text).join();
    if (code.length != 6 || _verificationId == null) return;
    await _signIn(PhoneAuthProvider.credential(
        verificationId: _verificationId!, smsCode: code));
  }

  Future<void> _signIn(AuthCredential credential) async {
    setState(() => _loading = true);
    try {
      final cred = await FirebaseAuth.instance.signInWithCredential(credential);
      final user = cred.user;
      if (user == null) return;
      final now = DateTime.now().toIso8601String();
      final collection = widget.role == 'driver' ? 'drivers' : 'users';
      await FirebaseFirestore.instance
          .collection(collection)
          .doc(user.uid)
          .set({
        'uid': user.uid,
        'name': _name.text.trim(),
        'phone': _fullPhone,
        'role': widget.role == 'driver' ? 'driver' : 'customer',
        'status': 'pending',
        'account_status': 'pending',
        if (widget.role == 'driver') 'verification_status': 'pending',
        'createdAt': now,
        if (widget.role == 'customer') 'wallet_balance': 0
      }, SetOptions(merge: true));
      if (mounted) {
        Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
                builder: (_) =>
                    SuccessScreen(role: widget.role, name: _name.text.trim())),
            (_) => false);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Verification failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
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
                        const SizedBox(height: 12),
                        Text('Phone Verification',
                            style: GoogleFonts.plusJakartaSans(
                                fontSize: 28, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 8),
                        Text(
                            _step == 0
                                ? 'Enter your Nigerian phone number'
                                : 'Enter the 6-digit code sent to $_fullPhone',
                            style: GoogleFonts.plusJakartaSans(
                                color: Colors.white.withValues(alpha: 0.55),
                                fontSize: 14)),
                        const SizedBox(height: 28),
                        if (_step == 0) ...[
                          TextFormField(
                              controller: _name,
                              decoration: const InputDecoration(
                                  labelText: 'Full Name')),
                          const SizedBox(height: 12),
                          Row(children: [
                            Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 16),
                                decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.06),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                        color: Colors.white
                                            .withValues(alpha: 0.1))),
                                child: Text('🇳🇬 +234',
                                    style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w800))),
                            const SizedBox(width: 10),
                            Expanded(
                                child: TextFormField(
                                    controller: _phone,
                                    keyboardType: TextInputType.phone,
                                    maxLength: 10,
                                    decoration: const InputDecoration(
                                        labelText: 'Phone Number',
                                        counterText: '')))
                          ]),
                          const SizedBox(height: 24),
                          SizedBox(
                              width: double.infinity,
                              height: 54,
                              child: ElevatedButton(
                                  onPressed: _loading ? null : _send,
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor: accent,
                                      foregroundColor: Colors.black,
                                      shape: const StadiumBorder()),
                                  child: Text(
                                      _loading ? 'Sending...' : 'Send OTP',
                                      style: GoogleFonts.plusJakartaSans(
                                          fontWeight: FontWeight.w800))))
                        ] else ...[
                          Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: List.generate(
                                  6,
                                  (i) => SizedBox(
                                      width: 45,
                                      height: 56,
                                      child: GlassCard(
                                          borderRadius: 12,
                                          padding: EdgeInsets.zero,
                                          child: TextField(
                                              controller: _otp[i],
                                              focusNode: _nodes[i],
                                              textAlign: TextAlign.center,
                                              maxLength: 1,
                                              keyboardType:
                                                  TextInputType.number,
                                              decoration: const InputDecoration(
                                                  counterText: '',
                                                  border: InputBorder.none),
                                              onChanged: (v) {
                                                if (v.isNotEmpty && i < 5) {
                                                  _nodes[i + 1].requestFocus();
                                                }
                                                if (_otp.every(
                                                    (c) => c.text.isNotEmpty)) {
                                                  _verify();
                                                }
                                              }))))),
                          const SizedBox(height: 20),
                          Center(
                              child: _resend > 0
                                  ? Text('Resend code in ${_resend}s',
                                      style: GoogleFonts.plusJakartaSans(
                                          color: Colors.white54))
                                  : TextButton(
                                      onPressed: _send,
                                      child: Text('Resend',
                                          style: TextStyle(color: accent))))
                        ]
                      ]))));
}
