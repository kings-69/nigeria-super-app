import 'package:flutter/material.dart';
import '../../widgets/app_back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared/shared.dart';

class SupportScreen extends StatefulWidget {
  const SupportScreen({super.key});
  @override
  State<SupportScreen> createState() => _SupportScreenState();
}

class _SupportScreenState extends State<SupportScreen> {
  static const _topics = [
    'Payment issue',
    'Account problem',
    'App not working',
    'Passenger complaint',
    'Document verification',
    'Other',
  ];

  String _selectedTopic = 'Payment issue';
  final _messageController = TextEditingController();
  bool _isLoading = false;
  List<Map<String, dynamic>> _tickets = [];

  @override
  void initState() {
    super.initState();
    _loadTickets();
  }

  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  Future<void> _loadTickets() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) setState(() => _tickets = []);
      return;
    }
    try {
      final snap = await FirebaseFirestore.instance
          .collection('support_tickets')
          .where('driver_id', isEqualTo: uid)
          .orderBy('created_at', descending: true)
          .limit(20)
          .get();
      if (mounted) {
        setState(() => _tickets = snap.docs.map((d) => d.data()).toList());
      }
    } catch (e, s) {
      await LoggerService.error('SupportScreen', 'load_tickets_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      if (mounted) setState(() => _tickets = []);
    }
  }

  Future<void> _submit() async {
    if (_messageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please describe your issue')),
      );
      return;
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance.collection('support_tickets').add({
        'driver_id': uid,
        'topic': _selectedTopic,
        'message': _messageController.text.trim(),
        'status': 'open',
        'created_at': DateTime.now().toIso8601String(),
      });
      if (mounted) {
        setState(() => _isLoading = false);
        _messageController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text("Ticket submitted! We'll respond within 24hrs.")),
        );
        _loadTickets();
      }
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
      appBar:
          AppBar(leading: const AppBackButton(), title: const Text('Support')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Submit a Ticket',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedTopic,
                    dropdownColor: cs.card,
                    decoration: const InputDecoration(labelText: 'Topic'),
                    items: _topics
                        .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                        .toList(),
                    onChanged: (v) => setState(() => _selectedTopic = v!),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _messageController,
                    maxLines: 4,
                    decoration: InputDecoration(
                      hintText: 'Describe your issue...',
                      hintStyle: TextStyle(color: cs.textSecondary),
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('Submit Ticket',
                              style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text('My Tickets',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  if (_tickets.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Center(
                        child: Text('No support tickets yet',
                            style: TextStyle(color: cs.textSecondary)),
                      ),
                    )
                  else
                    ..._tickets.map((t) => _TicketTile(data: t)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _TicketTile extends StatelessWidget {
  final Map<String, dynamic> data;
  const _TicketTile({required this.data});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final status = data['status'] as String? ?? 'open';
    final color = status == 'resolved'
        ? cs.appAccent
        : status == 'in_progress'
            ? cs.primary
            : cs.appOrange;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.border, width: 0.5),
      ),
      child: Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(data['topic'] ?? '',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          const SizedBox(height: 2),
          Text(data['message'] ?? '',
              style: TextStyle(color: cs.textSecondary, fontSize: 12),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
        ])),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(status.toUpperCase().replaceAll('_', ' '),
              style: TextStyle(
                  color: color, fontSize: 10, fontWeight: FontWeight.bold)),
        ),
      ]),
    );
  }
}
