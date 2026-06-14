import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared/shared.dart';
import '../theme/admin_theme.dart';

class SupportTicketsScreen extends StatefulWidget {
  const SupportTicketsScreen({super.key});
  @override
  State<SupportTicketsScreen> createState() => _SupportTicketsScreenState();
}

class _SupportTicketsScreenState extends State<SupportTicketsScreen> {
  String _filter = 'open';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Support Tickets',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
                children: ['open', 'in_progress', 'resolved']
                    .map((f) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(f.replaceAll('_', ' ').toUpperCase()),
                            selected: _filter == f,
                            onSelected: (_) => setState(() => _filter = f),
                            selectedColor: kPrimary.withValues(alpha: 0.2),
                            checkmarkColor: kPrimary,
                            labelStyle: TextStyle(
                                color: _filter == f ? kPrimary : kTextSec,
                                fontSize: 11),
                            backgroundColor: kCard,
                            side: BorderSide(
                                color: _filter == f ? kPrimary : kBorder,
                                width: 0.5),
                          ),
                        ))
                    .toList()),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('support_tickets')
                    .where('status', isEqualTo: _filter)
                    .orderBy('created_at', descending: true)
                    .snapshots(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(color: kPrimary));
                  }
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return Center(
                        child: Text('No $_filter tickets',
                            style: const TextStyle(color: kTextSec)));
                  }
                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (_, i) => _TicketCard(doc: docs[i]),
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

class _TicketCard extends StatefulWidget {
  final QueryDocumentSnapshot doc;
  const _TicketCard({required this.doc});
  @override
  State<_TicketCard> createState() => _TicketCardState();
}

class _TicketCardState extends State<_TicketCard> {
  bool _expanded = false;
  final _replyCtrl = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _replyCtrl.dispose();
    super.dispose();
  }

  Future<void> _updateStatus(String status) async {
    try {
      await FirebaseFirestore.instance
          .collection('support_tickets')
          .doc(widget.doc.id)
          .update({'status': status});
    } catch (e, s) {
      await LoggerService.error('SupportTickets', 'update_status_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'admin');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Something went wrong. Please try again.')));
      }
    }
  }

  Future<void> _sendReply() async {
    if (_replyCtrl.text.trim().isEmpty) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance
          .collection('support_tickets')
          .doc(widget.doc.id)
          .update({
        'admin_reply': _replyCtrl.text.trim(),
        'status': 'in_progress',
        'replied_at': DateTime.now().toIso8601String(),
      });
      if (mounted) {
        setState(() => _saving = false);
        _replyCtrl.clear();
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Reply sent')));
      }
    } catch (e, s) {
      await LoggerService.error('SupportTickets', 'send_reply_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'admin');
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Something went wrong. Please try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.doc.data() as Map<String, dynamic>;
    final status = d['status'] as String? ?? 'open';
    final statusColor = status == 'resolved'
        ? kAccent
        : status == 'in_progress'
            ? kPrimary
            : kOrange;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kBorder, width: 0.5)),
      child: Column(children: [
        ListTile(
          onTap: () => setState(() => _expanded = !_expanded),
          title: Text(d['topic'] ?? 'Support Request',
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 14)),
          subtitle: Text(d['message'] ?? '',
              style: const TextStyle(color: kTextSec, fontSize: 12),
              maxLines: _expanded ? null : 1,
              overflow: _expanded ? null : TextOverflow.ellipsis),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            statusBadge(status.replaceAll('_', ' ').toUpperCase(), statusColor),
            const SizedBox(width: 8),
            Icon(_expanded ? Icons.expand_less : Icons.expand_more,
                color: kTextSec),
          ]),
        ),
        if (_expanded) ...[
          const Divider(height: 0, color: kBorder),
          Padding(
            padding: const EdgeInsets.all(14),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (d['admin_reply'] != null) ...[
                const Text('Admin Reply:',
                    style: TextStyle(color: kTextSec, fontSize: 12)),
                const SizedBox(height: 4),
                Text(d['admin_reply'],
                    style: const TextStyle(color: Colors.white, fontSize: 13)),
                const SizedBox(height: 12),
              ],
              Row(children: [
                Expanded(
                    child: TextField(
                  controller: _replyCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: const InputDecoration(
                      hintText: 'Write a reply...',
                      hintStyle: TextStyle(color: kTextSec)),
                )),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _saving ? null : _sendReply,
                  child: _saving
                      ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Text('Reply', style: TextStyle(fontSize: 12)),
                ),
              ]),
              const SizedBox(height: 10),
              Row(children: [
                if (status != 'resolved')
                  TextButton(
                      onPressed: () => _updateStatus('resolved'),
                      child: const Text('Mark Resolved',
                          style: TextStyle(color: kAccent, fontSize: 12))),
                if (status == 'open')
                  TextButton(
                      onPressed: () => _updateStatus('in_progress'),
                      child: const Text('Mark In Progress',
                          style: TextStyle(color: kPrimary, fontSize: 12))),
              ]),
            ]),
          ),
        ],
      ]),
    );
  }
}
