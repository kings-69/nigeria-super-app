import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import '../../widgets/app_back_button.dart';
import 'package:image/image.dart' as img;
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared/shared.dart';
import '../../services/driver_auth_service.dart';
import '../../utils/responsive.dart';

const int _skipCompressionBytes = 200 * 1024;
const int _compressionWidth = 300;

class _ImageCompressionRequest {
  final Uint8List bytes;
  final int quality;

  const _ImageCompressionRequest({required this.bytes, required this.quality});
}

Uint8List compressImage(Uint8List bytes) {
  return _compressImageWithQuality(
    _ImageCompressionRequest(bytes: bytes, quality: 40),
  );
}

Uint8List _compressImageWithQuality(_ImageCompressionRequest request) {
  final decoded = img.decodeImage(request.bytes);
  if (decoded == null) return request.bytes;
  final resized = img.copyResize(decoded, width: _compressionWidth);
  return Uint8List.fromList(img.encodeJpg(resized, quality: request.quality));
}

class DocumentUploadScreen extends StatefulWidget {
  const DocumentUploadScreen({super.key});
  @override
  State<DocumentUploadScreen> createState() => _DocumentUploadScreenState();
}

class _DocumentUploadScreenState extends State<DocumentUploadScreen> {
  final _formKey = GlobalKey<FormState>();
  final _auth = DriverAuthService();
  final _picker = ImagePicker();
  final _ninCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();

  RideType _vehicleType = RideType.car;
  Uint8List? _idPhotoBytes;
  Uint8List? _vehiclePhotoBytes;
  Uint8List? _licensePhotoBytes;

  bool _isUploading = false;
  String? _compressingType;
  String _uploadStatus = '';

  @override
  void dispose() {
    _ninCtrl.dispose();
    _plateCtrl.dispose();
    super.dispose();
  }

  static const int _maxFirestoreImagePayloadBytes = 800 * 1024;

  Future<Uint8List> _compressImage(Uint8List bytes, {int quality = 40}) {
    if (bytes.length <= _skipCompressionBytes) return Future.value(bytes);
    return compute(
      _compressImageWithQuality,
      _ImageCompressionRequest(bytes: bytes, quality: quality),
    );
  }

  Future<void> _pickImage(String type) async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    try {
      setState(() => _compressingType = type);
      final bytes = await picked.readAsBytes();
      final compressed = await _compressImage(bytes);
      if (!mounted) return;
      setState(() {
        if (type == 'id') _idPhotoBytes = compressed;
        if (type == 'vehicle') _vehiclePhotoBytes = compressed;
        if (type == 'license') _licensePhotoBytes = compressed;
        _compressingType = null;
      });
    } catch (e, s) {
      await LoggerService.error('DocumentUpload', 'compress_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      if (!mounted) return;
      setState(() => _compressingType = null);
      final message = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  String _imageDataUri(Uint8List bytes) {
    return 'data:image/jpeg;base64,${base64Encode(bytes)}';
  }

  int _base64PayloadSize(Iterable<String> values) {
    return values.fold<int>(0, (total, value) => total + value.length);
  }

  Future<void> _submit() async {
    try {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();

      final formState = _formKey.currentState;
      if (formState == null) {
        throw Exception('Form is not ready. Please try again.');
      }
      if (!formState.validate()) return;

      final idBytes = _idPhotoBytes;
      final vehicleBytes = _vehiclePhotoBytes;
      final licenseBytes = _licensePhotoBytes;
      if (idBytes == null || vehicleBytes == null || licenseBytes == null) {
        throw Exception('Upload all required document photos');
      }

      final uid = _auth.currentUser?.uid;
      if (uid == null) {
        context.go('/login');
        return;
      }

      final nin = _ninCtrl.text.trim();
      final plate = _plateCtrl.text.trim().toUpperCase();
      if (nin.isEmpty || plate.isEmpty) {
        throw Exception('Complete all required fields before submitting.');
      }

      setState(() {
        _isUploading = true;
        _uploadStatus = 'Preparing government ID...';
      });

      var idPhotoBase64 = _imageDataUri(idBytes);

      if (!mounted) return;
      setState(() => _uploadStatus = 'Preparing vehicle photo...');
      var vehiclePhotoBase64 = _imageDataUri(vehicleBytes);

      if (!mounted) return;
      setState(() => _uploadStatus = 'Preparing driver license...');
      var licensePhotoBase64 = _imageDataUri(licenseBytes);

      if (_base64PayloadSize([
            idPhotoBase64,
            vehiclePhotoBase64,
            licensePhotoBase64,
          ]) >
          _maxFirestoreImagePayloadBytes) {
        if (!mounted) return;
        setState(() => _uploadStatus = 'Reducing image size...');
        final reducedImages = await Future.wait([
          _compressImage(idBytes, quality: 25),
          _compressImage(vehicleBytes, quality: 25),
          _compressImage(licenseBytes, quality: 25),
        ]);
        idPhotoBase64 = _imageDataUri(reducedImages[0]);
        vehiclePhotoBase64 = _imageDataUri(reducedImages[1]);
        licensePhotoBase64 = _imageDataUri(reducedImages[2]);
      }

      if (_base64PayloadSize([
            idPhotoBase64,
            vehiclePhotoBase64,
            licensePhotoBase64,
          ]) >
          _maxFirestoreImagePayloadBytes) {
        throw Exception(
            'Selected images are too large together. Please choose smaller photos.');
      }

      if (!mounted) return;
      setState(() => _uploadStatus = 'Saving verification details...');
      await FirebaseFirestore.instance.collection('drivers').doc(uid).update({
        // TODO: Replace base64 with Firebase Storage when Storage is activated.
        'documents': {
          'nin': nin,
          'vehicle_type': _vehicleType.name,
          'plate_number': plate,
          'id_photo_base64': idPhotoBase64,
          'vehicle_photo_base64': vehiclePhotoBase64,
          'license_photo_base64': licensePhotoBase64,
        },
        'nin': nin,
        'vehicle_type': _vehicleType.name,
        'vehicle_plate': plate,
        'verification_status': 'pending',
        'account_status': 'pending',
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      context.go('/pending');
    } catch (e, s) {
      await LoggerService.error('DocumentUpload', 'submit_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      if (mounted) {
        setState(() {
          _isUploading = false;
          _uploadStatus = '';
        });
        final message = e.toString().replaceFirst('Exception: ', '');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(message)),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          leading: const AppBackButton(),
          title: const Text('Driver Verification')),
      body: responsiveBody(
        SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Submit your verification details',
                    style:
                        TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                const Text(
                    'Your account stays under review until an admin approves it.',
                    style: TextStyle(color: Color(0xFF888888), fontSize: 13)),
                const SizedBox(height: 28),
                TextFormField(
                  controller: _ninCtrl,
                  restorationId: 'driver_documents_nin',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'NIN Number',
                    hintText: 'Enter your 11-digit NIN',
                  ),
                  validator: (v) {
                    final nin = v?.trim() ?? '';
                    if (nin.isEmpty) return 'NIN number is required';
                    if (!RegExp(r'^[0-9]{11}$').hasMatch(nin)) {
                      return 'NIN must be exactly 11 digits';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 20),
                const Text('Vehicle Type',
                    style: TextStyle(color: Color(0xFF888888), fontSize: 13)),
                const SizedBox(height: 10),
                Row(
                  children: RideType.values.map((type) {
                    final selected = _vehicleType == type;
                    final label = type == RideType.car
                        ? 'Car'
                        : type == RideType.bike
                            ? 'Bike'
                            : 'Keke';
                    final icon = type == RideType.car
                        ? Icons.directions_car_filled_outlined
                        : type == RideType.bike
                            ? Icons.two_wheeler_outlined
                            : Icons.electric_rickshaw_outlined;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                            right: type != RideType.keke ? 8 : 0),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => setState(() => _vehicleType = type),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            decoration: BoxDecoration(
                              color: selected
                                  ? const Color(0xFF6C63FF)
                                      .withValues(alpha: 0.18)
                                  : const Color(0xFF1A1A2E),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected
                                    ? const Color(0xFF6C63FF)
                                    : const Color(0xFF2D2D3D),
                                width: selected ? 1.5 : 0.5,
                              ),
                            ),
                            child: Column(children: [
                              Icon(icon,
                                  color: selected
                                      ? Colors.white
                                      : const Color(0xFF888888),
                                  size: 20),
                              const SizedBox(height: 6),
                              Text(label,
                                  style: TextStyle(
                                    color: selected
                                        ? Colors.white
                                        : const Color(0xFF888888),
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  )),
                            ]),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _plateCtrl,
                  restorationId: 'driver_documents_plate',
                  textCapitalization: TextCapitalization.characters,
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Vehicle Plate Number',
                    hintText: 'e.g. LAG-123-AB',
                  ),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? 'Vehicle plate number is required'
                      : null,
                ),
                const SizedBox(height: 24),
                _DocTile(
                  icon: Icons.badge_outlined,
                  title: 'Government ID Photo',
                  subtitle: 'National ID, passport, or voter card',
                  imageBytes: _idPhotoBytes,
                  isLoading: _compressingType == 'id',
                  onTap: () => _pickImage('id'),
                ),
                const SizedBox(height: 12),
                _DocTile(
                  icon: Icons.directions_car_outlined,
                  title: 'Vehicle Photo',
                  subtitle: 'Clear exterior photo of your vehicle',
                  imageBytes: _vehiclePhotoBytes,
                  isLoading: _compressingType == 'vehicle',
                  onTap: () => _pickImage('vehicle'),
                ),
                const SizedBox(height: 12),
                _DocTile(
                  icon: Icons.credit_card_outlined,
                  title: "Driver's License Photo",
                  subtitle: 'Front of your valid driver license',
                  imageBytes: _licensePhotoBytes,
                  isLoading: _compressingType == 'license',
                  onTap: () => _pickImage('license'),
                ),
                const SizedBox(height: 32),
                if (_isUploading) ...[
                  Center(
                      child: Text(_uploadStatus,
                          style: const TextStyle(color: Color(0xFF888888)))),
                  const SizedBox(height: 12),
                  const LinearProgressIndicator(color: Color(0xFF6C63FF)),
                ] else
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      onPressed: _submit,
                      child: const Text('Submit for Review'),
                    ),
                  ),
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
  final String title, subtitle;
  final Uint8List? imageBytes;
  final bool isLoading;
  final VoidCallback onTap;
  const _DocTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.imageBytes,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final uploaded = imageBytes != null;
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: isLoading ? null : onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1A2E),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: uploaded ? const Color(0xFF3ECF8E) : const Color(0xFF2D2D3D),
            width: uploaded ? 1.5 : 0.5,
          ),
        ),
        child: Row(children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color:
                  (uploaded ? const Color(0xFF3ECF8E) : const Color(0xFF6C63FF))
                      .withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: isLoading
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : uploaded
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.memory(imageBytes!, fit: BoxFit.cover))
                    : Icon(icon, color: const Color(0xFF6C63FF), size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Row(children: [
                  Flexible(
                      child: Text(title,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w600))),
                  const Text(' *',
                      style: TextStyle(color: Colors.redAccent, fontSize: 12)),
                ]),
                const SizedBox(height: 3),
                Text(
                    isLoading
                        ? 'Compressing...'
                        : uploaded
                            ? 'Uploaded'
                            : subtitle,
                    style: TextStyle(
                      color: uploaded
                          ? const Color(0xFF3ECF8E)
                          : const Color(0xFF888888),
                      fontSize: 12,
                    )),
              ])),
          Icon(
              isLoading
                  ? Icons.hourglass_top_outlined
                  : uploaded
                      ? Icons.check_circle
                      : Icons.upload_outlined,
              color:
                  uploaded ? const Color(0xFF3ECF8E) : const Color(0xFF555555)),
        ]),
      ),
    );
  }
}
