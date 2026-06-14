import 'package:flutter/material.dart';
import '../../widgets/app_back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared/shared.dart';

class DriverProfileScreen extends StatefulWidget {
  const DriverProfileScreen({super.key});
  @override
  State<DriverProfileScreen> createState() => _DriverProfileScreenState();
}

class _DriverProfileScreenState extends State<DriverProfileScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _plateController = TextEditingController();
  bool _editing = false;
  bool _loading = true;
  bool _saving = false;
  Map<String, dynamic> _data = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _plateController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final doc =
          await FirebaseFirestore.instance.collection('drivers').doc(uid).get();
      if (mounted) {
        final d = doc.data() ?? {};
        setState(() {
          _data = d;
          _nameController.text = d['name'] ?? '';
          _emailController.text = d['email'] ?? '';
          _phoneController.text = d['phone'] ?? '';
          _plateController.text = d['vehicle_plate'] ?? '';
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _save() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    setState(() => _saving = true);
    try {
      await FirebaseFirestore.instance.collection('drivers').doc(uid).update({
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'vehicle_plate': _plateController.text.trim().toUpperCase(),
      });
      if (mounted) {
        setState(() {
          _saving = false;
          _editing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Profile updated!')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not save profile. Please try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final name = _data['name'] ?? 'Driver';
    final rating = (_data['rating'] ?? 0.0).toDouble();
    final trips = (_data['total_trips'] ?? 0) as int;
    final vehicleType = _data['vehicle_type'] ?? 'car';
    final vehicleIcon = vehicleType == 'car'
        ? '🚗'
        : vehicleType == 'bike'
            ? '🏍'
            : '🛺';

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('My Profile'),
        actions: [
          TextButton(
            onPressed: _editing ? _save : () => setState(() => _editing = true),
            child: _saving
                ? SizedBox(
                    height: 16,
                    width: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: cs.primary))
                : Text(_editing ? 'Save' : 'Edit',
                    style: TextStyle(
                        color: cs.primary, fontWeight: FontWeight.w600)),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [AppTheme.primary, AppTheme.accent],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Center(
                            child: Text(
                              name.isNotEmpty ? name[0].toUpperCase() : 'D',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(name,
                            style: const TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Text('⭐', style: TextStyle(fontSize: 14)),
                              const SizedBox(width: 4),
                              Text(
                                  '${rating.toStringAsFixed(1)}  •  $trips trips',
                                  style: TextStyle(
                                      color: cs.textSecondary, fontSize: 13)),
                            ]),
                        const SizedBox(height: 24),
                        _buildField(context, 'Full Name', _nameController,
                            enabled: _editing),
                        const SizedBox(height: 12),
                        _buildField(context, 'Email', _emailController,
                            enabled: _editing,
                            keyboardType: TextInputType.emailAddress),
                        const SizedBox(height: 12),
                        _buildField(context, 'Phone Number', _phoneController,
                            enabled: _editing,
                            keyboardType: TextInputType.phone),
                        const SizedBox(height: 12),
                        _buildField(context, 'Plate Number', _plateController,
                            enabled: _editing),
                        const SizedBox(height: 20),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: cs.card,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: cs.border, width: 0.5),
                          ),
                          child: Row(children: [
                            Text(vehicleIcon,
                                style: const TextStyle(fontSize: 24)),
                            const SizedBox(width: 12),
                            Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(vehicleType.toUpperCase(),
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600)),
                                  Text(_data['vehicle_plate'] ?? '—',
                                      style: TextStyle(
                                          color: cs.textSecondary,
                                          fontSize: 12)),
                                ]),
                          ]),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildField(
      BuildContext context, String label, TextEditingController ctrl,
      {bool enabled = false, TextInputType? keyboardType}) {
    final cs = Theme.of(context).colorScheme;
    return TextField(
      controller: ctrl,
      enabled: enabled,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        fillColor: enabled ? cs.card : cs.surface,
      ),
    );
  }
}
