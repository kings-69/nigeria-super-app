import 'package:flutter/material.dart';
import '../../widgets/app_back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared/shared.dart';

class CancellationScreen extends StatefulWidget {
  final String rideId;
  const CancellationScreen({super.key, required this.rideId});

  @override
  State<CancellationScreen> createState() => _CancellationScreenState();
}

class _CancellationScreenState extends State<CancellationScreen> {
  static const _reasons = [
    'Passenger not at pickup',
    'Passenger requested cancellation',
    'Wrong pickup location',
    'Vehicle breakdown',
    'Safety concern',
    'Other',
  ];

  String? _selected;
  final _otherController = TextEditingController();
  bool _isLoading = false;

  @override
  void dispose() {
    _otherController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selected == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a reason')),
      );
      return;
    }
    final reason =
        _selected == 'Other' ? _otherController.text.trim() : _selected!;
    if (_selected == 'Other' && reason.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please describe the reason')),
      );
      return;
    }

    setState(() => _isLoading = true);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    try {
      await FirebaseFirestore.instance.collection('cancellations').add({
        'ride_id': widget.rideId,
        'driver_id': uid,
        'reason': reason,
        'cancelled_at': DateTime.now().toIso8601String(),
      });
      await FirebaseFirestore.instance
          .collection('rides')
          .doc(widget.rideId)
          .update({'status': 'cancelled'});
      if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Something went wrong. Please try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
          leading: const AppBackButton(), title: const Text('Cancel Trip')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Why are you cancelling?',
                      style:
                          TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('Please select a reason',
                      style: TextStyle(color: cs.textSecondary, fontSize: 13)),
                  const SizedBox(height: 20),
                  ..._reasons.map((r) => _ReasonTile(
                        label: r,
                        selected: _selected == r,
                        onTap: () => setState(() => _selected = r),
                      )),
                  if (_selected == 'Other') ...[
                    const SizedBox(height: 12),
                    TextField(
                      controller: _otherController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Describe the reason...',
                        hintStyle: TextStyle(color: cs.textSecondary),
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cs.appRed,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('Submit Cancellation',
                              style: TextStyle(
                                  fontWeight: FontWeight.bold, fontSize: 15)),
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

class _ReasonTile extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ReasonTile(
      {required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected ? cs.primary.withValues(alpha: 0.15) : cs.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? cs.primary : cs.border,
            width: selected ? 1.5 : 0.5,
          ),
        ),
        child: Row(children: [
          Expanded(
              child: Text(label,
                  style: TextStyle(
                    color: selected ? cs.onSurface : cs.textSecondary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  ))),
          if (selected) Icon(Icons.check_circle, color: cs.primary, size: 18),
        ]),
      ),
    );
  }
}
