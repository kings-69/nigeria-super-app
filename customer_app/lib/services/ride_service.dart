import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared/shared.dart';

class RideService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<String> createRide({
    required String userId,
    required String pickupLocation,
    required double pickupLat,
    required double pickupLng,
    required String destination,
    required double destLat,
    required double destLng,
    required RideType rideType,
    required double fare,
  }) async {
    // SECURITY: Verify the caller is the authenticated user — never trust a
    // userId passed from the UI without cross-checking Firebase Auth.
    final authUid = FirebaseAuth.instance.currentUser?.uid;
    if (authUid == null || authUid != userId) {
      throw Exception('Authentication required.');
    }

    // Validate coordinates — must be valid lat/lng ranges.
    // TODO: Re-enable strict coordinate validation after Google Maps API is activated
    if (pickupLat < -90 ||
        pickupLat > 90 ||
        pickupLng < -180 ||
        pickupLng > 180 ||
        destLat < -90 ||
        destLat > 90 ||
        destLng < -180 ||
        destLng > 180) {
      throw Exception('Invalid location coordinates.');
    }

    // Validate fare — must be positive and within a reasonable range.
    if (fare <= 0 || fare > 500000) {
      throw Exception('Invalid fare amount.');
    }

    // Sanitise string inputs — strip whitespace, enforce max length.
    final sanitisedPickup = pickupLocation
        .trim()
        .substring(0, pickupLocation.trim().length.clamp(0, 200));
    final sanitisedDest = destination
        .trim()
        .substring(0, destination.trim().length.clamp(0, 200));

    if (sanitisedPickup.isEmpty || sanitisedDest.isEmpty) {
      throw Exception('Pickup and destination are required.');
    }

    final rideKey = 'create_ride:$authUid';
    if (!RateLimiter.isAllowed(rideKey, maxCalls: 10, windowSeconds: 3600)) {
      throw Exception('Too many ride requests. Please wait before trying again.');
    }

    try {
      final docRef = _firestore.collection('rides').doc();
      final ride = RideModel(
        id: docRef.id,
        userId: authUid,
        pickupLocation: '$sanitisedPickup|$pickupLat,$pickupLng',
        destination: '$sanitisedDest|$destLat,$destLng',
        fare: fare,
        rideType: rideType,
        status: RideStatus.requested,
        createdAt: DateTime.now(),
      );
      await docRef.set(ride.toMap());
      await LoggerService.info('RideService', 'ride_requested',
          userId: authUid, extra: {'rideId': docRef.id}, appName: 'customer');
      _firestore.collection('app_stats').doc('totals').set({
        'totalRides': FieldValue.increment(1),
      }, SetOptions(merge: true)).catchError((_) {});
      return docRef.id;
    } catch (e, s) {
      await LoggerService.error('RideService', 'ride_request_failed',
          userId: authUid, errorMessage: e.toString(), stackTrace: s, appName: 'customer');
      rethrow;
    }
  }

  Stream<RideModel?> getRideStream(String rideId) {
    return _firestore.collection('rides').doc(rideId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return RideModel.fromMap(doc.data()!);
    });
  }

  Future<void> cancelRide(String rideId) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) throw Exception('Authentication required.');
    try {
      // Firestore rules enforce ownership — this is belt-and-suspenders.
      await _firestore.collection('rides').doc(rideId).update({
        'status': RideStatus.cancelled.name,
      });
      await LoggerService.warning('RideService', 'ride_cancelled',
          userId: uid, extra: {'rideId': rideId}, appName: 'customer');
    } catch (e, s) {
      await LoggerService.error('RideService', 'cancel_ride_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s, appName: 'customer');
      rethrow;
    }
  }

  Future<List<RideModel>> getUserRides(String userId) async {
    final authUid = FirebaseAuth.instance.currentUser?.uid;
    if (authUid == null || authUid != userId) return [];
    try {
      final snapshot = await _firestore
          .collection('rides')
          .where('user_id', isEqualTo: authUid)
          .orderBy('created_at', descending: true)
          .limit(50)
          .get();
      return snapshot.docs.map((doc) => RideModel.fromMap(doc.data())).toList();
    } catch (e, s) {
      await LoggerService.error('RideService', 'get_rides_failed',
          userId: authUid, errorMessage: e.toString(), stackTrace: s, appName: 'customer');
      return [];
    }
  }
}
