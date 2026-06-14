enum UserRole { customer, driver, company }

enum DriverStatus { pending, active, rejected, banned }

enum RideStatus { requested, accepted, ongoing, completed, cancelled }

enum RideType { car, bike, keke }

class AppConstants {
  static const String appName = 'RideApp';
  static const String currency = '₦';
  static const double carFarePerKm = 150.0;
  static const double bikeFarePerKm = 80.0;
  static const double kekeFarePerKm = 100.0;
  static const double baseFare = 200.0;
  static const double commissionPercent = 0.15;
  static const String googleMapsApiKey =
      ''; // TODO: REPLACE WITH REAL KEY BEFORE LAUNCH
  // TODO: REMOVE BEFORE LAUNCH — replace with real Paystack public key.
  // SECURITY: Only the PUBLIC key here. Secret key must NEVER be in Flutter code.
  static const String paystackPublicKey =
      'pk_test_f1d33e83acadc29e22e62d10f7336d09e5a4f514'; // TODO: REMOVE BEFORE LAUNCH — swap for live key
}
