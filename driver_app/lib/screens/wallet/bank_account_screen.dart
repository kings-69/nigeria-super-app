import 'package:flutter/material.dart';
import '../../widgets/app_back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared/shared.dart';

// All Nigerian banks supported by Paystack
const _nigeriaBanks = [
  'Access Bank',
  'Citibank Nigeria',
  'Ecobank Nigeria',
  'Fidelity Bank',
  'First Bank of Nigeria',
  'First City Monument Bank (FCMB)',
  'Globus Bank',
  'Guaranty Trust Bank (GTBank)',
  'Heritage Bank',
  'Keystone Bank',
  'Kuda Bank',
  'Moniepoint MFB',
  'Opay',
  'Palmpay',
  'Parallex Bank',
  'Polaris Bank',
  'Providus Bank',
  'Stanbic IBTC Bank',
  'Standard Chartered',
  'Sterling Bank',
  'SunTrust Bank',
  'Titan Trust Bank',
  'Union Bank',
  'United Bank for Africa (UBA)',
  'Unity Bank',
  'VFD Microfinance Bank',
  'Wema Bank',
  'Zenith Bank',
];

class BankAccountScreen extends StatefulWidget {
  const BankAccountScreen({super.key});
  @override
  State<BankAccountScreen> createState() => _BankAccountScreenState();
}

class _BankAccountScreenState extends State<BankAccountScreen> {
  final _accountNumberCtrl = TextEditingController();
  final _accountNameCtrl = TextEditingController();
  String _selectedBank = _nigeriaBanks.first;
  bool _saving = false;
  Map<String, dynamic>? _existing;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _accountNumberCtrl.dispose();
    _accountNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final doc =
          await FirebaseFirestore.instance.collection('drivers').doc(uid).get();
      final data = doc.data()?['bank_account'] as Map<String, dynamic>?;
      if (data != null && mounted) {
        setState(() {
          _existing = data;
          _selectedBank = data['bank_name'] ?? _nigeriaBanks.first;
          _accountNumberCtrl.text = data['account_number'] ?? '';
          _accountNameCtrl.text = data['account_name'] ?? '';
        });
      }
    } catch (e, s) {
      await LoggerService.error('BankAccount', 'load_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
    }
  }

  Future<void> _save() async {
    final number = _accountNumberCtrl.text.trim();
    final name = _accountNameCtrl.text.trim();

    if (number.length != 10 || !RegExp(r'^\d{10}$').hasMatch(number)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid 10-digit account number')),
      );
      return;
    }
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter account name')),
      );
      return;
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    setState(() => _saving = true);
    try {
      // SECURITY: Only store bank name, account number, and account name.
      // Raw card numbers must NEVER be stored here.
      await FirebaseFirestore.instance.collection('drivers').doc(uid).update({
        'bank_account': {
          'bank_name': _selectedBank,
          'account_number': number,
          'account_name': name,
          'updated_at': DateTime.now().toIso8601String(),
        },
      });
      if (mounted) {
        setState(() {
          _saving = false;
          _existing = {
            'bank_name': _selectedBank,
            'account_number': number,
            'account_name': name
          };
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bank account saved!')),
        );
      }
    } catch (e, s) {
      await LoggerService.error('BankAccount', 'save_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save. Please try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
          leading: const AppBackButton(), title: const Text('Bank Account')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_existing != null) ...[
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: cs.appAccent.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: cs.appAccent.withValues(alpha: 0.3)),
                      ),
                      child: Row(children: [
                        Icon(Icons.check_circle, color: cs.appAccent, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                            child: Text(
                          '${_existing!['bank_name']} • ${_existing!['account_number']}',
                          style: TextStyle(
                              color: cs.appAccent, fontWeight: FontWeight.w600),
                        )),
                      ]),
                    ),
                    const SizedBox(height: 20),
                    Text('Update bank account',
                        style:
                            TextStyle(color: cs.textSecondary, fontSize: 13)),
                    const SizedBox(height: 12),
                  ],
                  DropdownButtonFormField<String>(
                    initialValue: _selectedBank,
                    dropdownColor: cs.card,
                    decoration: const InputDecoration(labelText: 'Bank'),
                    items: _nigeriaBanks
                        .map((b) => DropdownMenuItem(value: b, child: Text(b)))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedBank = v!),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _accountNumberCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 10,
                    decoration: const InputDecoration(
                      labelText: 'Account Number',
                      counterText: '',
                      hintText: '10-digit account number',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _accountNameCtrl,
                    textCapitalization: TextCapitalization.words,
                    maxLength: 100,
                    decoration: const InputDecoration(
                      labelText: 'Account Name',
                      counterText: '',
                      hintText: 'As it appears on your bank account',
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Account name will be verified via Paystack before first withdrawal.',
                    style: TextStyle(color: cs.textSecondary, fontSize: 11),
                  ),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _saving ? null : _save,
                      child: _saving
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('Save Bank Account',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
