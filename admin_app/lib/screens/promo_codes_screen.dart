import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared/shared.dart';
import '../theme/admin_theme.dart';

class PromoCodesScreen extends StatefulWidget {
  const PromoCodesScreen({super.key});
  @override
  State<PromoCodesScreen> createState() => _PromoCodesScreenState();
}

class _PromoCodesScreenState extends State<PromoCodesScreen> {
  bool _showCreate = false;
  final _codeCtrl = TextEditingController();
  final _discountCtrl = TextEditingController();
  final _maxUsesCtrl = TextEditingController();
  DateTime _expiry = DateTime.now().add(const Duration(days: 30));

  @override
  void dispose() {
    _codeCtrl.dispose();
    _discountCtrl.dispose();
    _maxUsesCtrl.dispose();
    super.dispose();
  }

  Future<void> _create() async {
    if (_codeCtrl.text.isEmpty || _discountCtrl.text.isEmpty) return;
    try {
      await FirebaseFirestore.instance.collection('promo_codes').add({
        'code': _codeCtrl.text.trim().toUpperCase(),
        'discount_percent': int.tryParse(_discountCtrl.text) ?? 10,
        'max_uses': int.tryParse(_maxUsesCtrl.text) ?? 100,
        'uses': 0,
        'expiry_date': _expiry.toIso8601String(),
        'is_active': true,
        'created_at': DateTime.now().toIso8601String(),
      });
      if (mounted) {
        setState(() => _showCreate = false);
        _codeCtrl.clear();
        _discountCtrl.clear();
        _maxUsesCtrl.clear();
      }
    } catch (e, s) {
      await LoggerService.error('PromoCodes', 'create_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'admin');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Something went wrong. Please try again.')));
      }
    }
  }

  Future<void> _toggle(String docId, bool current) async {
    try {
      await FirebaseFirestore.instance
          .collection('promo_codes')
          .doc(docId)
          .update({'is_active': !current});
    } catch (e, s) {
      await LoggerService.error('PromoCodes', 'toggle_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'admin');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Something went wrong. Please try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Promo Codes',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold)),
              ElevatedButton.icon(
                onPressed: () => setState(() => _showCreate = !_showCreate),
                icon: Icon(_showCreate ? Icons.close : Icons.add, size: 16),
                label: Text(_showCreate ? 'Cancel' : 'Create Code'),
              ),
            ]),
            if (_showCreate) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                    color: kCard,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: kBorder, width: 0.5)),
                child: Column(children: [
                  Row(children: [
                    Expanded(
                        child: TextField(
                            controller: _codeCtrl,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                                labelText: 'Code (e.g. SAVE20)'),
                            textCapitalization: TextCapitalization.characters)),
                    const SizedBox(width: 12),
                    Expanded(
                        child: TextField(
                            controller: _discountCtrl,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white),
                            decoration: const InputDecoration(
                                labelText: 'Discount %'))),
                    const SizedBox(width: 12),
                    Expanded(
                        child: TextField(
                            controller: _maxUsesCtrl,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(color: Colors.white),
                            decoration:
                                const InputDecoration(labelText: 'Max Uses'))),
                    const SizedBox(width: 12),
                    TextButton.icon(
                      onPressed: () async {
                        final d = await showDatePicker(
                          context: context,
                          initialDate: _expiry,
                          firstDate: DateTime.now(),
                          lastDate:
                              DateTime.now().add(const Duration(days: 365)),
                        );
                        if (d != null && mounted) setState(() => _expiry = d);
                      },
                      icon: const Icon(Icons.calendar_today,
                          size: 14, color: kPrimary),
                      label: Text(
                          '${_expiry.day}/${_expiry.month}/${_expiry.year}',
                          style:
                              const TextStyle(color: kPrimary, fontSize: 12)),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                        onPressed: _create, child: const Text('Create')),
                  ]),
                ]),
              ),
            ],
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('promo_codes')
                    .orderBy('created_at', descending: true)
                    .snapshots(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(color: kPrimary));
                  }
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Center(
                        child: Text('No promo codes yet',
                            style: TextStyle(color: kTextSec)));
                  }
                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (_, i) {
                      final d = docs[i].data() as Map<String, dynamic>;
                      final isActive = d['is_active'] as bool? ?? true;
                      final uses = d['uses'] as int? ?? 0;
                      final maxUses = d['max_uses'] as int? ?? 100;
                      final expiry = d['expiry_date'] as String? ?? '';
                      return Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                            color: kCard,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: kBorder, width: 0.5)),
                        child: Row(children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: kPrimary.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(d['code'] ?? '',
                                style: const TextStyle(
                                    color: kPrimary,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                    letterSpacing: 1)),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                Text(
                                    '${d['discount_percent']}% off  •  $uses/$maxUses uses',
                                    style: const TextStyle(
                                        color: Colors.white, fontSize: 13)),
                                Text(
                                    'Expires: ${expiry.length >= 10 ? expiry.substring(0, 10) : expiry}',
                                    style: const TextStyle(
                                        color: kTextSec, fontSize: 11)),
                              ])),
                          statusBadge(isActive ? 'ACTIVE' : 'INACTIVE',
                              isActive ? kAccent : kTextSec),
                          const SizedBox(width: 8),
                          Switch(
                              value: isActive,
                              onChanged: (_) => _toggle(docs[i].id, isActive),
                              activeThumbColor: kAccent),
                        ]),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
