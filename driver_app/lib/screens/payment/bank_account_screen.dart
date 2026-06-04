import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';

class BankAccountScreen extends StatefulWidget {
  const BankAccountScreen({super.key});

  @override
  State<BankAccountScreen> createState() => _BankAccountScreenState();
}

class _BankAccountScreenState extends State<BankAccountScreen> {
  final _formKey = GlobalKey<FormState>();
  final _accountNumber = TextEditingController();
  final _bankName = TextEditingController();
  final _accountName = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _accountNumber.dispose();
    _bankName.dispose();
    _accountName.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance
          .collection('drivers')
          .doc(uid)
          .collection('bank_account')
          .doc('primary')
          .set({
        'accountNumber': _accountNumber.text.trim(),
        'bankName': _bankName.text.trim(),
        'accountName': _accountName.text.trim(),
        'addedAt': DateTime.now().toIso8601String(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Bank account saved successfully')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    final green = Theme.of(context).colorScheme.primary;
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
                height: 56,
                child: Row(children: [
                  IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.arrow_back_ios_new,
                          size: 20, color: text)),
                  Expanded(
                      child: Text('Bank Account',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                              color: text,
                              fontSize: 20,
                              fontWeight: FontWeight.w800))),
                  const SizedBox(width: 48),
                ])),
            const SizedBox(height: 12),
            GlassCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(22),
                child: Center(
                    child: Column(children: [
                  Icon(Icons.account_balance_outlined,
                      size: 48, color: green.withValues(alpha: 0.4)),
                  const SizedBox(height: 12),
                  Text('No bank account linked',
                      style: GoogleFonts.plusJakartaSans(
                          color: text,
                          fontSize: 16,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text('Add your account to withdraw earnings',
                      style: GoogleFonts.plusJakartaSans(
                          color: glass.textSecondary, fontSize: 13)),
                  const SizedBox(height: 14),
                  ElevatedButton(
                      onPressed: () {},
                      style: ElevatedButton.styleFrom(
                          backgroundColor: green,
                          foregroundColor: Colors.black,
                          shape: const StadiumBorder()),
                      child: Text('Add Bank Account',
                          style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.w800))),
                ]))),
            const SizedBox(height: 16),
            GlassCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(20),
                child: Form(
                    key: _formKey,
                    child: Column(children: [
                      TextFormField(
                          controller: _accountNumber,
                          keyboardType: TextInputType.number,
                          maxLength: 11,
                          decoration: const InputDecoration(
                              labelText: 'Account Number', counterText: ''),
                          validator: (v) => v == null || v.trim().length != 11
                              ? 'Enter 11 digit account number'
                              : null),
                      const SizedBox(height: 12),
                      TextFormField(
                          controller: _bankName,
                          decoration: const InputDecoration(
                              labelText: 'Bank Name',
                              hintText: 'GTBank, Access, First Bank'),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Bank name is required'
                              : null),
                      const SizedBox(height: 12),
                      TextFormField(
                          controller: _accountName,
                          decoration: const InputDecoration(
                              labelText: 'Account Name',
                              hintText: 'Account holder name'),
                          validator: (v) => v == null || v.trim().isEmpty
                              ? 'Account name is required'
                              : null),
                      const SizedBox(height: 16),
                      SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                              onPressed: _saving ? null : _save,
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: green,
                                  foregroundColor: Colors.black,
                                  shape: const StadiumBorder()),
                              child: Text(
                                  _saving ? 'Saving...' : 'Save Bank Account',
                                  style: GoogleFonts.plusJakartaSans(
                                      fontWeight: FontWeight.w800)))),
                      const SizedBox(height: 12),
                      Text(
                          'Your bank details are secured with 256-bit encryption',
                          style: GoogleFonts.plusJakartaSans(
                              color: glass.textSecondary, fontSize: 11)),
                    ]))),
          ]),
        ),
      ),
    );
  }
}
