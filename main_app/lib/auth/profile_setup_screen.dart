import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../shared/app_colors.dart';
import '../shared/constants.dart';
import '../shared/logger_service.dart';
import '../widgets/app_back_button.dart';

class ProfileSetupScreen extends StatefulWidget {
  final String role;
  final String? name;
  final String? email;
  final String? phone;
  final bool googleSignin;
  const ProfileSetupScreen({
    super.key,
    required this.role,
    this.name,
    this.email,
    this.phone,
    this.googleSignin = false,
  });
  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  final _passCtrl = TextEditingController();
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.name ?? '');
    _emailCtrl = TextEditingController(text: widget.email ?? '');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (!_formKey.currentState!.validate()) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      context.go('/category');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final role = UserRole.values.firstWhere((r) => r.name == widget.role,
          orElse: () => UserRole.customer);
      await FirebaseFirestore.instance.collection('users').doc(uid).set({
        'uid': uid,
        'name': _nameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'phone': widget.phone ??
            FirebaseAuth.instance.currentUser?.phoneNumber ??
            '',
        'role': role.name,
        'accountStatus': 'active',
        'averageRating': 0.0,
        'totalTrips': 0,
        'walletBalance': 0.0,
        'referralCode': uid.substring(0, 8).toUpperCase(),
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Increment global stats
      FirebaseFirestore.instance.collection('app_stats').doc('totals').set({
        'totalCustomers': FieldValue.increment(1),
      }, SetOptions(merge: true));

      await LoggerService.info('ProfileSetup', 'profile_created', userId: uid,
          appName: 'main');
      if (!mounted) return;

      if (role == UserRole.driver) {
        context.go('/driver-registration');
      } else {
        context.go('/customer-home');
      }
    } catch (e, s) {
      await LoggerService.error('ProfileSetup', 'save_failed',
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
          leading: const AppBackButton(fallbackRoute: '/category'),
          title: const Text('Set Up Profile')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Almost there!',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text('Tell us a bit about yourself',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 14)),
                    const SizedBox(height: 32),
                    TextFormField(
                      controller: _nameCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(labelText: 'Full Name'),
                      validator: (v) =>
                          v == null || v.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      style: const TextStyle(color: Colors.white),
                      decoration:
                          const InputDecoration(labelText: 'Email (optional)'),
                    ),
                    if (!widget.googleSignin) ...[
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _passCtrl,
                        obscureText: true,
                        style: const TextStyle(color: Colors.white),
                        decoration:
                            const InputDecoration(labelText: 'Password'),
                        validator: (v) =>
                            (v?.length ?? 0) < 6 ? 'Min 6 characters' : null,
                      ),
                    ],
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _continue,
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('Continue'),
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
