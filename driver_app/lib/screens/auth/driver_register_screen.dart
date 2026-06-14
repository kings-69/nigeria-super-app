import 'package:flutter/material.dart';
import '../../widgets/app_back_button.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';
import '../../services/driver_auth_service.dart';
import '../../services/driver_social_auth_service.dart';
import '../../utils/responsive.dart';
import '../../widgets/social_sign_in_buttons.dart';

enum _SignupMethod { phone, email }

class DriverRegisterScreen extends StatefulWidget {
  const DriverRegisterScreen({super.key});
  @override
  State<DriverRegisterScreen> createState() => _DriverRegisterScreenState();
}

class _DriverRegisterScreenState extends State<DriverRegisterScreen> {
  final _stepKeys = List.generate(4, (_) => GlobalKey<FormState>());
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _referralCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  final _auth = DriverAuthService();

  int _step = 0;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirm = true;
  RideType _vehicleType = RideType.car;
  _SignupMethod _method = _SignupMethod.phone;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    _phoneCtrl.dispose();
    _referralCtrl.dispose();
    _plateCtrl.dispose();
    super.dispose();
  }

  String get _methodLabel => _method == _SignupMethod.phone ? 'Phone' : 'Email';
  String get _vehicleLabel => _vehicleType == RideType.car
      ? 'Car'
      : _vehicleType == RideType.bike
          ? 'Bike'
          : 'Keke';

  void _setMethod(_SignupMethod method) {
    if (_isLoading) return;
    setState(() => _method = method);
  }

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

  void _next() {
    final form = _stepKeys[_step].currentState;
    if (form != null && !form.validate()) return;
    if (_step < 3) setState(() => _step++);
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
      await _auth.createDriverProfile(
        uid: user.uid,
        name: _nameCtrl.text.trim(),
        phone: '',
        email: _emailCtrl.text.trim(),
      );
      if (mounted) context.go('/upload-docs');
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
        children: List.generate(4, (index) {
          final active = index <= _step;
          return AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: active ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: active ? const Color(0xFF6C63FF) : const Color(0xFF444444),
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
        color: const Color(0xFF1A1A2E),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: const Color(0xFF2D2D3D), width: 0.5),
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
            color: active ? const Color(0xFF6C63FF) : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(label,
              style: TextStyle(
                  color: active ? Colors.white : const Color(0xFF888888),
                  fontWeight: FontWeight.w700)),
        ),
      );

  Widget _divider(String label) => Row(children: [
        const Expanded(child: Divider()),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child:
                Text(label, style: const TextStyle(color: Color(0xFF888888)))),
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
                    color: const Color(0xFF6C63FF),
                    borderRadius: BorderRadius.circular(18)),
                child: const Icon(Icons.directions_car,
                    color: Colors.white, size: 34),
              ),
              const SizedBox(height: 18),
              const Text('Welcome to RideApp',
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              const Text('Start earning today',
                  style: TextStyle(color: Color(0xFF888888))),
            ]),
          ),
          const SizedBox(height: 30),
          SocialSignInButtons(
            onGoogle: () =>
                _handleSocialSignIn(DriverSocialAuthService.signInWithGoogle),
            onApple: () =>
                _handleSocialSignIn(DriverSocialAuthService.signInWithApple),
          ),
          const SizedBox(height: 24),
          _divider('Or continue with'),
          const SizedBox(height: 18),
          _methodTabs(),
          const SizedBox(height: 18),
          if (_method == _SignupMethod.phone)
            TextFormField(
              controller: _phoneCtrl,
              restorationId: 'driver_register_phone',
              autofillHints: const [AutofillHints.telephoneNumber],
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                  labelText: 'Phone Number', hintText: '08012345678'),
              validator: _phoneValidator,
            )
          else
            TextFormField(
              controller: _emailCtrl,
              restorationId: 'driver_register_email',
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
            restorationId: 'driver_register_name',
            autofillHints: const [AutofillHints.name],
            decoration: const InputDecoration(labelText: 'Full Name'),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Full name is required' : null,
          ),
          if (_method == _SignupMethod.email) ...[
            const SizedBox(height: 12),
            TextFormField(
              controller: _passwordCtrl,
              restorationId: 'driver_register_password',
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
              restorationId: 'driver_register_confirm_password',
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
              restorationId: 'driver_register_referral',
              decoration: const InputDecoration(
                  labelText: 'Referral Code', hintText: 'Optional')),
        ]),
      );

  Widget _stepThree() => Form(
        key: _stepKeys[2],
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Vehicle Info',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 18),
          Row(
              children: RideType.values
                  .map((type) => Expanded(
                          child: Padding(
                        padding: EdgeInsets.only(
                            right: type != RideType.keke ? 8 : 0),
                        child: _vehicleCard(type),
                      )))
                  .toList()),
          const SizedBox(height: 16),
          TextFormField(
            controller: _plateCtrl,
            restorationId: 'driver_register_plate',
            textCapitalization: TextCapitalization.characters,
            decoration: const InputDecoration(
                labelText: 'Vehicle Plate Number', hintText: 'e.g. LAG-123-AB'),
            validator: (v) => v == null || v.trim().isEmpty
                ? 'Vehicle plate number is required'
                : null,
          ),
        ]),
      );

  Widget _vehicleCard(RideType type) {
    final selected = _vehicleType == type;
    final label = type == RideType.car
        ? 'Car'
        : type == RideType.bike
            ? 'Bike'
            : 'Keke';
    final icon = type == RideType.car
        ? Icons.directions_car_filled_outlined
        : type == RideType.bike
            ? Icons.two_wheeler_outlined
            : Icons.electric_rickshaw_outlined;
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => setState(() => _vehicleType = type),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: selected
              ? const Color(0xFF6C63FF).withValues(alpha: 0.18)
              : const Color(0xFF1A1A2E),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color:
                  selected ? const Color(0xFF6C63FF) : const Color(0xFF2D2D3D),
              width: selected ? 1.5 : 0.5),
        ),
        child: Column(children: [
          Icon(icon,
              color: selected ? Colors.white : const Color(0xFF888888),
              size: 20),
          const SizedBox(height: 6),
          Text(label,
              style: TextStyle(
                  color: selected ? Colors.white : const Color(0xFF888888),
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500)),
        ]),
      ),
    );
  }

  Widget _stepFour() => Form(
        key: _stepKeys[3],
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Review & Create Account',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          const SizedBox(height: 18),
          _summaryRow('Name',
              _nameCtrl.text.trim().isEmpty ? '-' : _nameCtrl.text.trim()),
          _summaryRow('Sign-in method', _methodLabel),
          _summaryRow('Vehicle type', _vehicleLabel),
          _summaryRow('Plate number', _plateCtrl.text.trim().toUpperCase()),
        ]),
      );

  Widget _summaryRow(String label, String value) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
            color: const Color(0xFF1A1A2E),
            borderRadius: BorderRadius.circular(12)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: const TextStyle(color: Color(0xFF888888), fontSize: 12)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ]),
      );

  Widget _currentStep() => switch (_step) {
        0 => _stepOne(),
        1 => _stepTwo(),
        2 => _stepThree(),
        _ => _stepFour()
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          leading: const AppBackButton(),
          title: const Text('Create Driver Account')),
      body: responsiveBody(
        SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
                      _isLoading ? null : (_step == 3 ? _createAccount : _next),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : Text(_step == 3 ? 'Create Account' : 'Next'),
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
