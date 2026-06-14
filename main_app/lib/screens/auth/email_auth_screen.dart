import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_back_button.dart';
import '../success_screen.dart';
import '../../widgets/skeletons.dart';

class EmailAuthScreen extends StatefulWidget {
  final String role;
  const EmailAuthScreen({super.key, required this.role});
  @override
  State<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends State<EmailAuthScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _ref = TextEditingController();
  bool _signup = true;
  bool _obscure = true;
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
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _ref.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      UserCredential cred;
      if (_signup) {
        cred = await FirebaseAuth.instance.createUserWithEmailAndPassword(
            email: _email.text.trim(), password: _password.text);
        await _createProfile(
            cred.user!.uid, _name.text.trim(), _email.text.trim());
      } else {
        cred = await FirebaseAuth.instance.signInWithEmailAndPassword(
            email: _email.text.trim(), password: _password.text);
        await _checkRole(cred.user!.uid);
      }
      if (mounted) {
        Navigator.pushAndRemoveUntil(
            context,
            MaterialPageRoute(
                builder: (_) => SuccessScreen(
                    role: widget.role,
                    name: _signup
                        ? _name.text.trim()
                        : (_email.text.split('@').first))),
            (_) => false);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(e.message ?? 'Authentication failed')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _createProfile(String uid, String name, String email) async {
    final now = DateTime.now().toIso8601String();
    if (widget.role == 'customer') {
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'uid': uid,
        'name': name,
        'email': email,
        'role': 'customer',
        'status': 'pending',
        'account_status': 'pending',
        'createdAt': now,
        'wallet_balance': 0,
        if (_ref.text.trim().isNotEmpty) 'referral_code': _ref.text.trim()
      });
    } else {
      await FirebaseFirestore.instance.collection('drivers').doc(uid).set({
        'uid': uid,
        'name': name,
        'email': email,
        'role': 'driver',
        'status': 'pending',
        'account_status': 'pending',
        'verification_status': 'pending',
        'createdAt': now,
        if (_ref.text.trim().isNotEmpty) 'referral_code': _ref.text.trim()
      });
    }
  }

  Future<void> _checkRole(String uid) async {
    final collection = widget.role == 'driver' ? 'drivers' : 'users';
    final doc =
        await FirebaseFirestore.instance.collection(collection).doc(uid).get();
    if (!doc.exists || doc.data()?['role'] != widget.role) {
      throw FirebaseAuthException(
          code: 'wrong-role',
          message: 'This account is not registered as ${widget.role}.');
    }
  }

  Future<void> _reset() async {
    if (_email.text.trim().isEmpty) return;
    await FirebaseAuth.instance
        .sendPasswordResetEmail(email: _email.text.trim());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Password reset email sent')));
    }
  }

  @override
  Widget build(BuildContext context) => _showSkeleton
      ? const Scaffold(body: AuthScreenSkeleton())
      : Scaffold(
          body: SafeArea(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Form(
                      key: _form,
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                        const AppBackButton(),
                            const SizedBox(height: 14),
                            Text(
                                widget.role == 'driver'
                                    ? 'Driver Email Access'
                                    : 'Rider Email Access',
                                style: GoogleFonts.plusJakartaSans(
                                    fontSize: 28, fontWeight: FontWeight.w800)),
                            const SizedBox(height: 18),
                            Row(children: [
                              _Tab('Signup', _signup,
                                  () => setState(() => _signup = true), accent),
                              const SizedBox(width: 10),
                              _Tab('Login', !_signup,
                                  () => setState(() => _signup = false), accent)
                            ]),
                            const SizedBox(height: 22),
                            if (_signup)
                              TextFormField(
                                  controller: _name,
                                  decoration:
                                      const InputDecoration(labelText: 'Name'),
                                  validator: (v) =>
                                      v == null || v.trim().isEmpty
                                          ? 'Name is required'
                                          : null),
                            if (_signup) const SizedBox(height: 12),
                            TextFormField(
                                controller: _email,
                                decoration:
                                    const InputDecoration(labelText: 'Email'),
                                keyboardType: TextInputType.emailAddress,
                                validator: (v) => v == null || !v.contains('@')
                                    ? 'Enter a valid email'
                                    : null),
                            const SizedBox(height: 12),
                            TextFormField(
                                controller: _password,
                                obscureText: _obscure,
                                decoration: InputDecoration(
                                    labelText: 'Password',
                                    suffixIcon: IconButton(
                                        onPressed: () => setState(
                                            () => _obscure = !_obscure),
                                        icon: Icon(_obscure
                                            ? Icons.visibility_outlined
                                            : Icons.visibility_off_outlined))),
                                validator: (v) => v == null || v.length < 8
                                    ? 'Minimum 8 characters'
                                    : null),
                            if (_signup) ...[
                              const SizedBox(height: 12),
                              TextFormField(
                                  controller: _ref,
                                  decoration: const InputDecoration(
                                      labelText: 'Referral code (optional)'))
                            ],
                            if (!_signup)
                              Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                      onPressed: _reset,
                                      child: Text('Forgot password?',
                                          style: TextStyle(color: accent)))),
                            const SizedBox(height: 22),
                            SizedBox(
                                width: double.infinity,
                                height: 54,
                                child: ElevatedButton(
                                    onPressed: _loading ? null : _submit,
                                    style: ElevatedButton.styleFrom(
                                        backgroundColor: accent,
                                        foregroundColor: Colors.black,
                                        shape: const StadiumBorder()),
                                    child: Text(
                                        _loading
                                            ? 'Please wait...'
                                            : (_signup
                                                ? 'Create Account'
                                                : 'Login'),
                                        style: GoogleFonts.plusJakartaSans(
                                            fontWeight: FontWeight.w800)))),
                          ])))));
}

class _Tab extends StatelessWidget {
  final String text;
  final bool active;
  final VoidCallback onTap;
  final Color color;
  const _Tab(this.text, this.active, this.onTap, this.color);
  @override
  Widget build(BuildContext context) => Expanded(
      child: GestureDetector(
          onTap: onTap,
          child: Container(
              padding: const EdgeInsets.symmetric(vertical: 10),
              decoration: BoxDecoration(
                  color: active ? color : Colors.white.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(50),
                  border: Border.all(
                      color: active
                          ? color
                          : Colors.white.withValues(alpha: 0.1))),
              child: Text(text,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                      color: active ? Colors.black : Colors.white,
                      fontWeight: FontWeight.w800)))));
}
