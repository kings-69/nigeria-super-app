import 'dart:io';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import '../shared/app_colors.dart';
import '../shared/constants.dart';
import '../shared/logger_service.dart';
import '../widgets/app_back_button.dart';

class DriverRegistrationScreen extends StatefulWidget {
  const DriverRegistrationScreen({super.key});
  @override
  State<DriverRegistrationScreen> createState() =>
      _DriverRegistrationScreenState();
}

class _DriverRegistrationScreenState extends State<DriverRegistrationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _ninCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  final _colorCtrl = TextEditingController();
  RideType _vehicleType = RideType.car;
  File? _licenseFront;
  File? _licenseBack;
  bool _isLoading = false;
  final _picker = ImagePicker();

  @override
  void dispose() {
    _ninCtrl.dispose();
    _plateCtrl.dispose();
    _colorCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImage(bool isFront) async {
    final picked =
        await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (picked == null) return;
    setState(() {
      if (isFront) {
        _licenseFront = File(picked.path);
      } else {
        _licenseBack = File(picked.path);
      }
    });
  }

  Future<String?> _uploadFile(File file, String path) async {
    try {
      final ref = FirebaseStorage.instance.ref().child(path);
      await ref.putFile(file);
      return await ref.getDownloadURL();
    } catch (_) {
      return null;
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_licenseFront == null || _licenseBack == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please upload both sides of your license')),
      );
      return;
    }
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    setState(() => _isLoading = true);
    try {
      final frontUrl =
          await _uploadFile(_licenseFront!, 'drivers/$uid/license_front.jpg');
      final backUrl =
          await _uploadFile(_licenseBack!, 'drivers/$uid/license_back.jpg');

      final batch = FirebaseFirestore.instance.batch();
      final driverRef =
          FirebaseFirestore.instance.collection('drivers').doc(uid);
      batch.set(driverRef, {
        'uid': uid,
        'nin': _ninCtrl.text.trim(),
        'vehicleType': _vehicleType.name,
        'vehiclePlate': _plateCtrl.text.trim().toUpperCase(),
        'vehicleColor': _colorCtrl.text.trim(),
        'licenseFront': frontUrl,
        'licenseBack': backUrl,
        'status': DriverStatus.pending.name,
        'isOnline': false,
        'averageRating': 0.0,
        'totalTrips': 0,
        'walletBalance': 0.0,
        'scamReported': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
      // Update user role
      final userRef = FirebaseFirestore.instance.collection('users').doc(uid);
      batch.update(userRef, {'role': UserRole.driver.name});
      // Increment stats
      final statsRef =
          FirebaseFirestore.instance.collection('app_stats').doc('totals');
      batch.set(statsRef, {'totalDrivers': FieldValue.increment(1)},
          SetOptions(merge: true));
      await batch.commit();

      await LoggerService.info('DriverReg', 'driver_registered', userId: uid,
          appName: 'main');
      if (mounted) context.go('/pending-approval');
    } catch (e, s) {
      await LoggerService.error('DriverReg', 'registration_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'main');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Registration failed. Please try again.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
          backgroundColor: AppColors.background,
          leading: const AppBackButton(fallbackRoute: '/category'),
          title: const Text('Driver Registration')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Verify your identity',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 8),
                    const Text('Required to start accepting rides',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 14)),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _ninCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 11,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                          labelText: 'NIN (National ID Number)',
                          counterText: ''),
                      validator: (v) => (v?.length ?? 0) != 11
                          ? 'NIN must be 11 digits'
                          : null,
                    ),
                    const SizedBox(height: 14),
                    // Vehicle type
                    const Text('Vehicle Type',
                        style: TextStyle(
                            color: AppColors.textSecondary, fontSize: 13)),
                    const SizedBox(height: 8),
                    Row(
                        children: RideType.values.map((t) {
                      final selected = _vehicleType == t;
                      final label = t == RideType.car
                          ? '🚗 Car'
                          : t == RideType.bike
                              ? '🏍 Bike'
                              : '🛺 Keke';
                      return Expanded(
                        child: GestureDetector(
                          onTap: () => setState(() => _vehicleType = t),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: EdgeInsets.only(
                                right: t != RideType.keke ? 8 : 0),
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.primary.withValues(alpha: 0.2)
                                  : AppColors.card,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                  color: selected
                                      ? AppColors.primary
                                      : AppColors.border,
                                  width: selected ? 1.5 : 0.5),
                            ),
                            child: Text(label,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : AppColors.textSecondary,
                                    fontSize: 12)),
                          ),
                        ),
                      );
                    }).toList()),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _plateCtrl,
                      textCapitalization: TextCapitalization.characters,
                      style: const TextStyle(color: Colors.white),
                      decoration: const InputDecoration(
                          labelText: 'Plate Number (e.g. LAG-123-AB)'),
                      validator: (v) =>
                          v == null || v.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _colorCtrl,
                      style: const TextStyle(color: Colors.white),
                      decoration:
                          const InputDecoration(labelText: 'Vehicle Color'),
                      validator: (v) =>
                          v == null || v.isEmpty ? 'Required' : null,
                    ),
                    const SizedBox(height: 20),
                    // License upload
                    _UploadTile(
                        label: "Driver's License (Front)",
                        file: _licenseFront,
                        onTap: () => _pickImage(true)),
                    const SizedBox(height: 10),
                    _UploadTile(
                        label: "Driver's License (Back)",
                        file: _licenseBack,
                        onTap: () => _pickImage(false)),
                    const SizedBox(height: 32),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _submit,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.accent),
                      child: _isLoading
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Text('Submit for Approval',
                              style: TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _UploadTile extends StatelessWidget {
  final String label;
  final File? file;
  final VoidCallback onTap;
  const _UploadTile(
      {required this.label, required this.file, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
                color: file != null ? AppColors.accent : AppColors.border,
                width: file != null ? 1.5 : 0.5),
          ),
          child: Row(children: [
            Icon(file != null ? Icons.check_circle : Icons.upload_outlined,
                color:
                    file != null ? AppColors.accent : AppColors.textSecondary,
                size: 20),
            const SizedBox(width: 12),
            Expanded(
                child: Text(file != null ? 'Uploaded ✓' : label,
                    style: TextStyle(
                        color: file != null
                            ? AppColors.accent
                            : AppColors.textSecondary,
                        fontSize: 13))),
          ]),
        ),
      );
}
