import 'enums.dart';

class DriverModel {
  final String id;
  final String name;
  final String phone;
  final String email;
  final RideType vehicleType;
  final String vehiclePlate;
  final String? licenseDoc;
  final DriverStatus status;
  final double rating;
  final DateTime createdAt;

  DriverModel({
    required this.id,
    required this.name,
    required this.phone,
    required this.email,
    required this.vehicleType,
    required this.vehiclePlate,
    this.licenseDoc,
    this.status = DriverStatus.pending,
    this.rating = 0.0,
    required this.createdAt,
  });

  factory DriverModel.fromMap(Map<String, dynamic> map) => DriverModel(
        id: map['id'] ?? '',
        name: map['name'] ?? '',
        phone: map['phone'] ?? '',
        email: map['email'] ?? '',
        vehicleType: RideType.values.firstWhere(
          (e) => e.name == map['vehicle_type'],
          orElse: () => RideType.car,
        ),
        vehiclePlate: map['vehicle_plate'] ?? '',
        licenseDoc: map['license_doc'],
        status: DriverStatus.values.firstWhere(
          (e) => e.name == map['status'],
          orElse: () => DriverStatus.pending,
        ),
        rating: (map['rating'] ?? 0).toDouble(),
        createdAt: map['created_at'] != null
            ? DateTime.tryParse(map['created_at']) ?? DateTime.now()
            : DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'phone': phone,
        'email': email,
        'vehicle_type': vehicleType.name,
        'vehicle_plate': vehiclePlate,
        'license_doc': licenseDoc,
        'status': status.name,
        'rating': rating,
        'created_at': createdAt.toIso8601String(),
      };
}
