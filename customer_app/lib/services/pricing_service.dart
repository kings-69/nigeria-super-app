import 'dart:math';
import 'package:shared/shared.dart';

class PricingService {
  // Calculate distance between two coordinates (Haversine formula)
  double calculateDistance(double lat1, double lng1, double lat2, double lng2) {
    const earthRadius = 6371; // km

    final dLat = _toRadians(lat2 - lat1);
    final dLng = _toRadians(lng2 - lng1);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_toRadians(lat1)) *
            cos(_toRadians(lat2)) *
            sin(dLng / 2) *
            sin(dLng / 2);

    final c = 2 * atan2(sqrt(a), sqrt(1 - a));

    return earthRadius * c;
  }

  double _toRadians(double degrees) => degrees * pi / 180;

  // Calculate fare based on ride type and distance
  double calculateFare(RideType rideType, double distanceKm) {
    double baseFare = AppConstants.baseFare;
    double ratePerKm;

    switch (rideType) {
      case RideType.car:
        ratePerKm = AppConstants.carFarePerKm;
        break;
      case RideType.bike:
        ratePerKm = AppConstants.bikeFarePerKm;
        break;
      case RideType.keke:
        ratePerKm = AppConstants.kekeFarePerKm;
        break;
    }

    return baseFare + (distanceKm * ratePerKm);
  }

  // Get fare estimate with all ride types
  Map<RideType, double> getFareEstimates(double distanceKm) {
    return {
      RideType.car: calculateFare(RideType.car, distanceKm),
      RideType.bike: calculateFare(RideType.bike, distanceKm),
      RideType.keke: calculateFare(RideType.keke, distanceKm),
    };
  }
}
