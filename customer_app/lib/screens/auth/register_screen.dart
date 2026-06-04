import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/auth_service.dart';
import '../../services/social_auth_service.dart';
import '../../widgets/social_sign_in_buttons.dart';

enum _SignupMethod { phone, email }

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _stepKeys = List.generate(3, (_) => GlobalKey<FormState>());
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _referralCtrl = TextEditingController();
  final _auth = AuthService();

  int _step = 0;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  _SignupMethod _method = _SignupMethod.phone;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _phoneCtrl.dispose();
    _referralCtrl.dispose();
    super.dispose();
  }

  void _setMethod(_SignupMethod method) {
    if (_isLoading) return;
    setState(() => _method = method);
  }

  String get _methodLabel => _method == _SignupMethod.phone ? 'Phone' : 'Email';

  String? _phoneValidator(String? value) {
    if (_method != _SignupMethod.phone) return null;
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    final phone = value.trim().replaceAll(RegExp(r'[\s()-]'), '');
    if (!RegExp(r'^(?:\+234[0-9]{10}|0[0-9]{10})$').hasMatch(phone)) {
      return 'Enter a valid Nigerian phone number';
    }
    return null;
  }

  String? _emailValidator(String? value) {
    if (_method != _SignupMethod.email) return null;
    if (value == null || value.trim().isEmpty) {
      return 'Email is required';
    }
    if (!RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.trim())) {
      return 'Enter a valid email';
    }
    return null;
  }

  String? _passwordValidator(String? value) {
    if (_method != _SignupMethod.email) return null;
    final password = value ?? '';
    if (password.length < 8) {
      return 'Use at least 8 characters';
    }
    if (!RegExp(r'[A-Z]').hasMatch(password)) {
      return 'Include at least one uppercase letter';
    }
    if (!RegExp(r'\d').hasMatch(password)) {
      return 'Include at least one number';
    }
    return null;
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

  void _next() {
    final form = _stepKeys[_step].currentState;
    if (form != null && !form.validate()) return;
    if (_step < 2) setState(() => _step++);
  }

  void _back() {
    if (_step > 0) setState(() => _step--);
  }

  Future<void> _createAccount() async {
    final form = _stepKeys[_step].currentState;
    if (form != null && !form.validate()) return;

    if (_method == _SignupMethod.phone) {
      context.go('/set-password', extra: _phoneCtrl.text.trim());
      return;
    }

    setState(() => _isLoading = true);
    try {
      final credential = await _auth.createEmailPasswordAccount(
        email: _emailCtrl.text.trim(),
        password: _passwordCtrl.text,
      );
      final user = credential.user;
      if (user == null) throw Exception('Registration failed.');
      await _auth.createUserProfile(
        uid: user.uid,
        name: _nameCtrl.text.trim(),
        phone: '',
        email: _emailCtrl.text.trim(),
      );
      if (mounted) context.go('/home');
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      final message = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Widget _progressDots() => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(3, (index) {
          final active = index <= _step;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: active ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: active ? const Color(0xFFF5A623) : Colors.grey.shade700,
              borderRadius: BorderRadius.circular(999),
            ),
          );
        }),
      );

  Widget _methodTabs() {
    final phone = _method == _SignupMethod.phone;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(children: [
        Expanded(child: _tab('Phone', _SignupMethod.phone, phone)),
        Expanded(child: _tab('Email', _SignupMethod.email, !phone)),
      ]),
    );
  }

  Widget _tab(String label, _SignupMethod method, bool active) => InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _setMethod(method),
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

  Widget _divider(String label) => Row(children: [
        const Expanded(child: Divider()),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(label, style: const TextStyle(color: Colors.grey))),
        const Expanded(child: Divider()),
      ]);

  Widget _stepOne() => Form(
        key: _stepKeys[0],
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Center(
            child: Column(children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                    color: const Color(0xFFF5A623),
                    borderRadius: BorderRadius.circular(18)),
                child:
                    const Icon(Icons.local_taxi, color: Colors.white, size: 34),
              ),
              const SizedBox(height: 18),
              const Text('Welcome to RideApp',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              const Text('Get a ride in minutes',
                  style: TextStyle(color: Colors.grey)),
            ]),
          ),
          const SizedBox(height: 30),
          SocialSignInButtons(
            onGoogle: () =>
                _handleSocialSignIn(SocialAuthService.signInWithGoogle),
            onApple: () =>
                _handleSocialSignIn(SocialAuthService.signInWithApple),
          ),
          const SizedBox(height: 24),
          _divider('Or continue with'),
          const SizedBox(height: 18),
          _methodTabs(),
          const SizedBox(height: 18),
          if (_method == _SignupMethod.phone)
            TextFormField(
              controller: _phoneCtrl,
              restorationId: 'customer_register_phone',
              autofillHints: const [AutofillHints.telephoneNumber],
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                  labelText: 'Phone Number', hintText: '08012345678'),
              validator: _phoneValidator,
            )
          else
            TextFormField(
              controller: _emailCtrl,
              restorationId: 'customer_register_email',
              autofillHints: const [AutofillHints.email],
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email Address'),
              validator: _emailValidator,
            ),
        ]),
      );

  Widget _stepTwo() => Form(
        key: _stepKeys[1],
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Personal Details',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 18),
          TextFormField(
            controller: _nameCtrl,
            restorationId: 'customer_register_name',
            autofillHints: const [AutofillHints.name],
            decoration: const InputDecoration(labelText: 'Full Name'),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Full name is required' : null,
          ),
          if (_method == _SignupMethod.email) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordCtrl,
              restorationId: 'customer_register_password',
              autofillHints: const [AutofillHints.newPassword],
              obscureText: _obscurePassword,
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
              validator: _passwordValidator,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _confirmCtrl,
              restorationId: 'customer_register_confirm_password',
              autofillHints: const [AutofillHints.newPassword],
              obscureText: _obscureConfirm,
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
              validator: (v) =>
                  v != _passwordCtrl.text ? 'Passwords do not match' : null,
            ),
          ],
          const SizedBox(height: 12),
          TextFormField(
              controller: _referralCtrl,
              restorationId: 'customer_register_referral',
              decoration: const InputDecoration(
                  labelText: 'Referral Code', hintText: 'Optional')),
        ]),
      );

  Widget _stepThree() => Form(
        key: _stepKeys[2],
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Review & Create Account',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 18),
          _summaryRow('Name',
              _nameCtrl.text.trim().isEmpty ? '-' : _nameCtrl.text.trim()),
          _summaryRow('Sign-in method', _methodLabel),
          if (_method == _SignupMethod.email)
            _summaryRow('Email', _emailCtrl.text.trim()),
          if (_method == _SignupMethod.phone)
            _summaryRow('Phone', _phoneCtrl.text.trim()),
        ]),
      );

  Widget _summaryRow(String label, String value) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      );

  Widget _currentStep() =>
      switch (_step) { 0 => _stepOne(), 1 => _stepTwo(), _ => _stepThree() };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Create Account',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Set up your RideApp account',
                style: TextStyle(color: Color(0xFFAAAAAA), fontSize: 14)),
            const SizedBox(height: 28),
            _progressDots(),
            const SizedBox(height: 28),
            _currentStep(),
            const SizedBox(height: 28),
            Row(children: [
              if (_step > 0)
                Expanded(
                    child: OutlinedButton(
                        onPressed: _isLoading ? null : _back,
                        child: const Text('Back'))),
              if (_step > 0) const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed:
                      _isLoading ? null : (_step == 2 ? _createAccount : _next),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(_step == 2 ? 'Create Account' : 'Next'),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            Center(
                child: TextButton(
                    onPressed: () => context.go('/login'),
                    child: const Text('Already have an account? Login'))),
          ]),
        ),
      ),
    );
  }
}
