// TODO: REMOVE BEFORE LAUNCH — replace empty string with real Google Maps API key.
// Key must be restricted to this app's bundle ID / SHA-1 in Google Cloud Console.
// TODO: REMOVE BEFORE LAUNCH — replace placeholder with real Paystack public key.
// SECURITY: Only the PUBLIC key belongs here. The SECRET key must NEVER appear
// in Flutter code — it belongs exclusively in your backend (Cloud Functions).
class AppKeys {
  static const String googleMapsApiKey = ''; // TODO: REPLACE WITH REAL KEY
  static const String paystackPublicKey = 'pk_test_f1d33e83acadc29e22e62d10f7336d09e5a4f514'; // TODO: REMOVE BEFORE LAUNCH — swap for live key
}

class AppConstants {
  static const String appName = 'RideApp'; // TODO: update app name before launch
  static const String currency = '₦';
  static const String countryCode = '+234';

  static const double carFarePerKm = 150.0;
  static const double bikeFarePerKm = 80.0;
  static const double kekeFarePerKm = 100.0;

  static const double baseFare = 200.0;
  static const double commissionPercent = 0.20;

  // Input validation limits
  static const int maxNameLength = 100;
  static const int maxLocationLength = 200;
  static const double maxFare = 500000.0;
  static const double minFare = 1.0;
}
