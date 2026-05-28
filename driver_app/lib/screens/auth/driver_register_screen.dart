import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/driver_auth_service.dart';
import '../../services/driver_social_auth_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/social_sign_in_buttons.dart';

enum _RegisterMode { phone, email }

class DriverRegisterScreen extends StatefulWidget {
  const DriverRegisterScreen({super.key});
  @override
  State<DriverRegisterScreen> createState() => _DriverRegisterScreenState();
}

class _DriverRegisterScreenState extends State<DriverRegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _phoneOnlyCtrl = TextEditingController();
  final _auth = DriverAuthService();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  _RegisterMode _registerMode = _RegisterMode.phone;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _phoneOnlyCtrl.dispose();
    super.dispose();
  }

  void _setRegisterMode(_RegisterMode mode) {
    if (_registerMode == mode || _isLoading) return;
    setState(() => _registerMode = mode);
  }

  String? _phoneValidator(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    final digits = value.trim().replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10 || digits.length > 11) {
      return 'Enter a valid Nigerian phone number';
    }
    return null;
  }

  String? _passwordValidator(String? value) {
    final password = value ?? '';
    if (password.length < 8) return 'Use at least 8 characters';
    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return 'Include at least one uppercase letter';
    }
    if (!RegExp(r'\d').hasMatch(password)) {
      return 'Include at least one number';
    }
    return null;
  }

  Future<void> _registerWithEmail() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isLoading = true);
    try {
      final credential = await _auth.createEmailPasswordAccount(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
      );
      final user = credential.user;
      if (user == null) throw Exception('Registration failed.');
      await _auth.createDriverProfile(
        uid: user.uid,
        name: _nameCtrl.text.trim(),
        phone: '',
        email: _emailCtrl.text.trim(),
      );
      if (mounted) context.go('/upload-docs');
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        final message = e.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  void _continueWithPhone() {
    final error = _phoneValidator(_phoneOnlyCtrl.text);
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    context.go('/set-password', extra: _phoneOnlyCtrl.text.trim());
  }

  Future<void> _handleSocialSignIn(Future<bool> Function() signIn) async {
    try {
      await signIn();
      if (!mounted || _auth.currentUser == null) return;
      context.go('/upload-docs');
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign-in failed. Please try again.')),
        );
      }
    }
  }

  Widget _modeTabs() {
    final phoneActive = _registerMode == _RegisterMode.phone;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFF2D2D3D), width: 0.5),
      ),
      child: Row(children: [
        Expanded(child: _modeButton('Phone', _RegisterMode.phone, phoneActive)),
        Expanded(
            child: _modeButton('Email', _RegisterMode.email, !phoneActive)),
      ]),
    );
  }

  Widget _modeButton(String label, _RegisterMode mode, bool active) => InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _setRegisterMode(mode),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? const Color(0xFF6C63FF) : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(label,
              style: TextStyle(
                  color: active ? Colors.white : const Color(0xFF888888),
                  fontWeight: FontWeight.w700)),
        ),
      );

  Widget _phoneFields() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextFormField(
          controller: _phoneOnlyCtrl,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            labelText: 'Phone Number',
            hintText: '08012345678',
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _continueWithPhone,
            child: const Text('Continue'),
          ),
        ),
      ]);

  Widget _emailFields() =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextFormField(
          controller: _nameCtrl,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Full Name'),
          validator: (v) {
            if (_registerMode != _RegisterMode.email) return null;
            return v == null || v.trim().isEmpty
                ? 'Full name is required'
                : null;
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _emailCtrl,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(labelText: 'Email Address'),
          validator: (v) {
            if (_registerMode != _RegisterMode.email) return null;
            if (v == null || v.trim().isEmpty) return 'Email is required';
            if (!v.contains('@')) return 'Enter a valid email';
            return null;
          },
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _passwordCtrl,
          obscureText: _obscurePassword,
          textInputAction: TextInputAction.next,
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
          validator: (v) => _registerMode == _RegisterMode.email
              ? _passwordValidator(v)
              : null,
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: _confirmCtrl,
          obscureText: _obscureConfirm,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            labelText: 'Confirm Password',
            suffixIcon: IconButton(
              tooltip: _obscureConfirm ? 'Show password' : 'Hide password',
              onPressed: () =>
                  setState(() => _obscureConfirm = !_obscureConfirm),
              icon: Icon(_obscureConfirm
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined),
            ),
          ),
          validator: (v) {
            if (_registerMode != _RegisterMode.email) return null;
            return v != _passwordCtrl.text ? 'Passwords do not match' : null;
          },
        ),
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _registerWithEmail,
            child: _isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : const Text('Sign Up'),
          ),
        ),
      ]);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Driver Account')),
      body: responsiveBody(
        SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Start your driver profile',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              const Text(
                  'Create your account first. Vehicle details come next.',
                  style: TextStyle(color: Color(0xFF888888), fontSize: 13)),
              const SizedBox(height: 24),
              _modeTabs(),
              const SizedBox(height: 24),
              if (_registerMode == _RegisterMode.phone)
                _phoneFields()
              else
                _emailFields(),
              const SizedBox(height: 24),
              SocialSignInButtons(
                onGoogle: () => _handleSocialSignIn(
                    DriverSocialAuthService.signInWithGoogle),
                onApple: () => _handleSocialSignIn(
                    DriverSocialAuthService.signInWithApple),
              ),
              const SizedBox(height: 12),
              Center(
                child: TextButton(
                  onPressed: () => context.go('/login'),
                  child: const Text('Already have an account? Login'),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
