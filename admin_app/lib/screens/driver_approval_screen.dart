import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/admin_theme.dart';

class DriverApprovalScreen extends StatefulWidget {
  const DriverApprovalScreen({super.key});
  @override
  State<DriverApprovalScreen> createState() => _DriverApprovalScreenState();
}

class _DriverApprovalScreenState extends State<DriverApprovalScreen> {
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _driversStream;
  String _filter = 'pending';

  @override
  void initState() {
    super.initState();
    _driversStream = FirebaseFirestore.instance
        .collection('drivers')
        .orderBy('created_at', descending: true)
        .limit(150)
        .snapshots();
  }

  Future<void> _approve(String uid) async {
    try {
      await FirebaseFirestore.instance.collection('drivers').doc(uid).update({
        'status': 'active',
        'account_status': 'active',
        'verification_status': 'approved',
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Driver approved')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Something went wrong. Please try again.')),
        );
      }
    }
  }

  Future<void> _reject(String uid) async {
    final reasonCtrl = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: kCard,
        title:
            const Text('Reject Driver', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: reasonCtrl,
          style: const TextStyle(color: Colors.white),
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'Reason for rejection...',
            hintStyle: TextStyle(color: kTextSec),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, reasonCtrl.text.trim()),
            style: ElevatedButton.styleFrom(backgroundColor: kRed),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
    reasonCtrl.dispose();
    if (reason == null) return;
    try {
      await FirebaseFirestore.instance.collection('drivers').doc(uid).update({
        'status': 'rejected',
        'account_status': 'rejected',
        'verification_status': 'rejected',
        'rejection_reason':
            reason.isEmpty ? 'Application rejected by admin' : reason,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Driver rejected')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Something went wrong. Please try again.')),
        );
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
            const Text('Driver Approvals',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(
                children: const ['pending', 'active', 'rejected']
                    .map((f) => Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: FilterChip(
                            label: Text(f.toUpperCase()),
                            selected: _filter == f,
                            onSelected: (_) => setState(() => _filter = f),
                            selectedColor: kPrimary.withValues(alpha: 0.2),
                            checkmarkColor: kPrimary,
                            labelStyle: TextStyle(
                                color: _filter == f ? kPrimary : kTextSec,
                                fontSize: 12),
                            backgroundColor: kCard,
                            side: BorderSide(
                                color: _filter == f ? kPrimary : kBorder,
                                width: 0.5),
                          ),
                        ))
                    .toList()),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _driversStream,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(color: kPrimary));
                  }
                  final docs = (snap.data?.docs ?? [])
                      .where((doc) => doc.data()['status'] == _filter)
                      .toList(growable: false);
                  if (docs.isEmpty) {
                    return Center(
                        child: Text('No $_filter drivers',
                            style: const TextStyle(color: kTextSec)));
                  }
                  return ListView.builder(
                    key: PageStorageKey<String>('driver-approvals-$_filter'),
                    itemCount: docs.length,
                    itemBuilder: (_, i) {
                      final d = docs[i].data();
                      final uid = docs[i].id;
                      return _DriverCard(
                        key: ValueKey<String>('driver-$uid'),
                        data: d,
                        uid: uid,
                        showApprove: _filter == 'pending',
                        showReject: _filter != 'rejected',
                        onApprove: () => _approve(uid),
                        onReject: () => _reject(uid),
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

class _DriverCard extends StatelessWidget {
  final Map<String, dynamic> data;
  final String uid;
  final bool showApprove, showReject;
  final VoidCallback onApprove, onReject;
  const _DriverCard(
      {super.key,
      required this.data,
      required this.uid,
      required this.showApprove,
      required this.showReject,
      required this.onApprove,
      required this.onReject});

  @override
  Widget build(BuildContext context) {
    final docs = data['documents'] as Map<String, dynamic>? ?? {};
    final nin = docs['nin'] as String? ?? data['nin'] as String? ?? '';
    final vehicleType = docs['vehicle_type'] as String? ??
        data['vehicle_type'] as String? ??
        '';
    final plateNumber = docs['plate_number'] as String? ??
        data['vehicle_plate'] as String? ??
        '';
    final idPhoto = docs['id_photo_base64'] as String? ??
        docs['id_photo_url'] as String? ??
        docs['gov_id_url'] as String?;
    final vehiclePhoto = docs['vehicle_photo_base64'] as String? ??
        docs['vehicle_photo_url'] as String?;
    final licensePhoto = docs['license_photo_base64'] as String? ??
        docs['license_photo_url'] as String? ??
        docs['license_url'] as String?;
    final verStatus = data['verification_status'] as String? ?? 'pending';
    final rejReason = data['rejection_reason'] as String?;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: kCard,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBorder, width: 0.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        // Header
        Row(children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
                color: kPrimary.withValues(alpha: 0.15),
                shape: BoxShape.circle),
            child: Center(
                child: Text(
              (data['name'] as String? ?? 'D')[0].toUpperCase(),
              style: const TextStyle(
                  color: kPrimary, fontWeight: FontWeight.bold, fontSize: 18),
            )),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(data['name'] ?? 'Unknown',
                    style: const TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w600)),
                Text(data['phone'] ?? data['email'] ?? '',
                    style: const TextStyle(color: kTextSec, fontSize: 12)),
              ])),
          statusBadge(
              verStatus.toUpperCase(),
              verStatus == 'approved'
                  ? kAccent
                  : verStatus == 'rejected'
                      ? kRed
                      : kOrange),
        ]),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _InfoPill('NIN', nin.isEmpty ? 'Missing' : nin),
            _InfoPill('Vehicle',
                vehicleType.isEmpty ? 'Missing' : vehicleType.toUpperCase()),
            _InfoPill('Plate', plateNumber.isEmpty ? 'Missing' : plateNumber),
          ],
        ),
        if (rejReason != null && rejReason.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text('Reason: $rejReason',
              style: const TextStyle(color: kRed, fontSize: 12)),
        ],
        // TODO: Replace base64 with Firebase Storage when Storage is activated.
        if (idPhoto != null ||
            vehiclePhoto != null ||
            licensePhoto != null) ...[
          const SizedBox(height: 12),
          const Text('Submitted Documents',
              style: TextStyle(color: kTextSec, fontSize: 12)),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(children: [
              if (idPhoto != null) _DocImage('ID Photo', idPhoto),
              if (vehiclePhoto != null)
                _DocImage('Vehicle Photo', vehiclePhoto),
              if (licensePhoto != null)
                _DocImage('License Photo', licensePhoto),
            ]),
          ),
        ],
        if (showApprove || showReject) ...[
          const SizedBox(height: 12),
          Row(children: [
            if (showApprove) ...[
              ElevatedButton(
                onPressed: onApprove,
                style: ElevatedButton.styleFrom(
                    backgroundColor: kAccent,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8)),
                child: const Text('Approve',
                    style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.bold,
                        fontSize: 12)),
              ),
              const SizedBox(width: 8),
            ],
            if (showReject)
              OutlinedButton(
                onPressed: onReject,
                style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: kRed),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 8)),
                child: const Text('Reject',
                    style: TextStyle(color: kRed, fontSize: 12)),
              ),
          ]),
        ],
      ]),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final String label;
  final String value;
  const _InfoPill(this.label, this.value);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: kBorder, width: 0.5),
        ),
        child: RichText(
          text: TextSpan(
            style: const TextStyle(fontSize: 12, color: kTextSec),
            children: [
              TextSpan(text: '$label: '),
              TextSpan(
                text: value,
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ),
      );
}

class _DocImage extends StatelessWidget {
  final String label;
  final String source;
  const _DocImage(this.label, this.source);

  bool get _isBase64 => source.startsWith('data:image/');

  ImageProvider? get _imageProvider {
    if (!_isBase64) return NetworkImage(source);
    final commaIndex = source.indexOf(',');
    if (commaIndex == -1) return null;
    try {
      return MemoryImage(base64Decode(source.substring(commaIndex + 1)));
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = _imageProvider;
    return GestureDetector(
      onTap: provider == null
          ? null
          : () => showDialog(
                context: context,
                builder: (_) => Dialog(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Padding(
                        padding: const EdgeInsets.all(8),
                        child: Text(label,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold))),
                    Image(
                        image: provider,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('Could not load image'),
                            )),
                  ]),
                ),
              ),
      child: Container(
        margin: const EdgeInsets.only(right: 10),
        width: 80,
        height: 80,
        decoration: BoxDecoration(
          color: kSurface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: kBorder, width: 0.5),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: provider == null
              ? const Icon(Icons.broken_image, color: kTextSec)
              : Image(
                  image: provider,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      const Icon(Icons.broken_image, color: kTextSec)),
        ),
      ),
    );
  }
}
