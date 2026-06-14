import 'dart:io';
import 'package:flutter/material.dart';
import '../../widgets/app_back_button.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared/shared.dart';

class DocumentsScreen extends StatefulWidget {
  const DocumentsScreen({super.key});
  @override
  State<DocumentsScreen> createState() => _DocumentsScreenState();
}

class _DocumentsScreenState extends State<DocumentsScreen> {
  final _picker = ImagePicker();
  Map<String, dynamic> _docStatus = {};
  bool _loading = true;

  static const _docs = [
    {
      'key': 'profile_photo',
      'label': 'Profile Photo',
      'icon': Icons.person_outline
    },
    {
      'key': 'license',
      'label': "Driver's License",
      'icon': Icons.credit_card_outlined
    },
    {
      'key': 'vehicle_reg',
      'label': 'Vehicle Registration',
      'icon': Icons.directions_car_outlined
    },
    {'key': 'bvn', 'label': 'BVN Document', 'icon': Icons.fingerprint},
  ];

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final doc =
          await FirebaseFirestore.instance.collection('drivers').doc(uid).get();
      if (mounted) {
        setState(() {
          _docStatus = doc.data()?['documents'] ?? {};
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _upload(String key) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    final picked =
        await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked == null) return;

    if (mounted) setState(() => _docStatus[key] = 'uploading');

    try {
      final ref = FirebaseStorage.instance
          .ref()
          .child('drivers/$uid/documents/$key.jpg');
      await ref.putFile(File(picked.path));
      final url = await ref.getDownloadURL();

      await FirebaseFirestore.instance.collection('drivers').doc(uid).update({
        'documents.$key': 'pending',
        'documents.${key}_url': url,
      });

      if (mounted) setState(() => _docStatus[key] = 'pending');
    } catch (e) {
      if (mounted) {
        setState(() => _docStatus[key] = null);
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Upload failed. Please try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          leading: const AppBackButton(), title: const Text('My Documents')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      Text('Upload your documents for verification',
                          style: TextStyle(
                              color:
                                  Theme.of(context).colorScheme.textSecondary,
                              fontSize: 13)),
                      const SizedBox(height: 16),
                      ..._docs.map((d) {
                        final key = d['key'] as String;
                        final status = _docStatus[key] as String?;
                        return _DocTile(
                          icon: d['icon'] as IconData,
                          label: d['label'] as String,
                          status: status,
                          onUpload: () => _upload(key),
                        );
                      }),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _DocTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? status;
  final VoidCallback onUpload;
  const _DocTile(
      {required this.icon,
      required this.label,
      required this.status,
      required this.onUpload});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    Color badgeColor;
    String badgeLabel;
    switch (status) {
      case 'verified':
        badgeColor = cs.appAccent;
        badgeLabel = 'Verified ✓';
      case 'pending':
        badgeColor = cs.appOrange;
        badgeLabel = 'Under Review';
      case 'rejected':
        badgeColor = cs.appRed;
        badgeLabel = 'Rejected';
      case 'uploading':
        badgeColor = cs.primary;
        badgeLabel = 'Uploading...';
      default:
        badgeColor = cs.textSecondary;
        badgeLabel = 'Not Uploaded';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.border, width: 0.5),
      ),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: cs.primary, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(badgeLabel,
                  style: TextStyle(
                      color: badgeColor,
                      fontSize: 11,
                      fontWeight: FontWeight.w600)),
            ),
          ]),
        ),
        if (status != 'verified' && status != 'uploading')
          TextButton(
            onPressed: onUpload,
            child: Text(status == null ? 'Upload' : 'Re-upload',
                style: TextStyle(color: cs.primary, fontSize: 12)),
          ),
      ]),
    );
  }
}
