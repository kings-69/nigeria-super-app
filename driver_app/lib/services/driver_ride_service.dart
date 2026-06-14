import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:shared/shared.dart';

class DriverRideService {
  final _db = FirebaseFirestore.instance;

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  Future<String?> get _uidWhenReady async {
    final current = FirebaseAuth.instance.currentUser;
    if (current != null) return current.uid;
    try {
      return await FirebaseAuth.instance
          .authStateChanges()
          .where((u) => u != null)
          .map((u) => u!.uid)
          .first
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      return null;
    }
  }

  Future<void> setOnlineStatus(bool isOnline,
      {double? lat, double? lng}) async {
    final uid = await _uidWhenReady;
    if (uid == null) return;
    try {
      await _db.collection('drivers').doc(uid).update({
        'is_online': isOnline,
        if (lat != null) 'lat': lat,
        if (lng != null) 'lng': lng,
        'last_seen': DateTime.now().toIso8601String(),
      });
    } catch (e, s) {
      await LoggerService.error('DriverRideService', 'set_online_status_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      rethrow;
    }
  }

  Stream<List<RideModel>> incomingRidesStream({required String vehicleType}) {
    return _db
        .collection('rides')
        .where('status', isEqualTo: RideStatus.requested.name)
        .where('ride_type', isEqualTo: vehicleType)
        .orderBy('created_at', descending: true)
        .limit(10)
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => RideModel.fromMap(d.data())).toList());
  }

  Future<List<RideModel>> getIncomingRides({required String vehicleType}) async {
    try {
      final snap = await _db
          .collection('rides')
          .where('status', isEqualTo: RideStatus.requested.name)
          .where('ride_type', isEqualTo: vehicleType)
          .orderBy('created_at', descending: true)
          .limit(10)
          .get();
      return snap.docs.map((d) => RideModel.fromMap(d.data())).toList();
    } catch (e, s) {
      debugPrint('RIDES ERROR FULL: ${e.toString()}');
      debugPrint('RIDES ERROR TYPE: ${e.runtimeType}');
      await LoggerService.error(
          'DriverRideService', 'get_incoming_rides_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      return [];
    }
  }

  Future<void> acceptRide(String rideId) async {
    final uid = _uid;
    if (uid == null) throw Exception('Driver not authenticated');
    try {
      await _db.collection('rides').doc(rideId).update({
        'driver_id': uid,
        'status': RideStatus.accepted.name,
      });
      await LoggerService.info('DriverRideService', 'ride_accepted',
          userId: uid, extra: {'rideId': rideId},
          appName: 'driver');
    } catch (e, s) {
      await LoggerService.error('DriverRideService', 'accept_ride_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      rethrow;
    }
  }

  Future<void> updateRideStatus(String rideId, RideStatus status) async {
    final uid = _uid;
    if (uid == null) throw Exception('Driver not authenticated');
    try {
      final doc = await _db.collection('rides').doc(rideId).get();
      if (!doc.exists) throw Exception('Ride not found');
      final ride = RideModel.fromMap(doc.data()!);
      if (ride.driverId != uid) throw Exception('Not authorized');
      await _db.collection('rides').doc(rideId).update({'status': status.name});
      if (status == RideStatus.completed) {
        await LoggerService.info('DriverRideService', 'ride_completed',
            userId: uid, extra: {'rideId': rideId},
            appName: 'driver');
      } else if (status == RideStatus.cancelled) {
        await LoggerService.warning('DriverRideService', 'ride_cancelled',
            userId: uid, extra: {'rideId': rideId},
            appName: 'driver');
      }
    } catch (e, s) {
      await LoggerService.error('DriverRideService', 'update_status_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      rethrow;
    }
  }

  Future<List<RideModel>> getCompletedRides() async {
    final uid = _uid;
    if (uid == null) return [];
    try {
      final snap = await _db
          .collection('rides')
          .where('driver_id', isEqualTo: uid)
          .where('status', isEqualTo: RideStatus.completed.name)
          .orderBy('created_at', descending: true)
          .get();
      return snap.docs.map((d) => RideModel.fromMap(d.data())).toList();
    } catch (e, s) {
      await LoggerService.error(
          'DriverRideService', 'get_completed_rides_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      return [];
    }
  }
}
