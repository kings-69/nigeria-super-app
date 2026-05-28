import 'enums.dart';

class RideModel {
  final String id;
  final String userId;
  final String? driverId;
  final String pickupLocation;
  final String destination;
  final double fare;
  final RideType rideType;
  final RideStatus status;
  final DateTime createdAt;

  RideModel({
    required this.id,
    required this.userId,
    this.driverId,
    required this.pickupLocation,
    required this.destination,
    required this.fare,
    required this.rideType,
    this.status = RideStatus.requested,
    required this.createdAt,
  });

  factory RideModel.fromMap(Map<String, dynamic> map) => RideModel(
        id: map['id'] ?? '',
        userId: map['user_id'] ?? '',
        driverId: map['driver_id'],
        pickupLocation: map['pickup_location'] ?? '',
        destination: map['destination'] ?? '',
        fare: (map['fare'] ?? 0).toDouble(),
        rideType: RideType.values.firstWhere(
          (e) => e.name == map['ride_type'],
          orElse: () => RideType.car,
        ),
        status: RideStatus.values.firstWhere(
          (e) => e.name == map['status'],
          orElse: () => RideStatus.requested,
        ),
        createdAt: map['created_at'] != null
            ? DateTime.tryParse(map['created_at']) ?? DateTime.now()
            : DateTime.now(),
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'user_id': userId,
        'driver_id': driverId,
        'pickup_location': pickupLocation,
        'destination': destination,
        'fare': fare,
        'ride_type': rideType.name,
        'status': status.name,
        'created_at': createdAt.toIso8601String(),
      };
}
