import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared/shared.dart';
import 'package:url_launcher/url_launcher.dart';
import 'trip_summary_screen.dart';
import 'cancellation_screen.dart';

enum TripStatus { toPickup, passengerOnboard }

class ActiveTripScreen extends StatefulWidget {
  final RideModel ride;
  final String passengerName;
  final String passengerPhone;

  const ActiveTripScreen({
    super.key,
    required this.ride,
    required this.passengerName,
    required this.passengerPhone,
  });

  @override
  State<ActiveTripScreen> createState() => _ActiveTripScreenState();
}

class _ActiveTripScreenState extends State<ActiveTripScreen> {
  TripStatus _status = TripStatus.toPickup;
  final _startTime = DateTime.now();

  // Cancellation lock state
  bool _cancellationLocked = false;
  DateTime? _lockStartTime;
  Timer? _lockTimer;
  int _lockSecondsRemaining = 0;
  static const _lockDurationSeconds = 300; // 5 minutes
  static const _lockDistanceMeters = 100.0;

  StreamSubscription<Position>? _positionSub;

  @override
  void initState() {
    super.initState();
    _startProximityWatch();
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    _positionSub?.cancel();
    super.dispose();
  }

  /// Watch driver position; lock cancellation when within 100m of pickup
  void _startProximityWatch() {
    if (kIsWeb) return;
    final pickupParts = widget.ride.pickupLocation.split('|');
    if (pickupParts.length < 2) return;
    final coords = pickupParts[1].split(',');
    if (coords.length < 2) return;
    final pickupLat = double.tryParse(coords[0]);
    final pickupLng = double.tryParse(coords[1]);
    if (pickupLat == null || pickupLng == null) return;

    _positionSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 10,
      ),
    ).listen((pos) {
      if (_cancellationLocked) return;
      final dist = Geolocator.distanceBetween(
          pos.latitude, pos.longitude, pickupLat, pickupLng);
      if (dist <= _lockDistanceMeters) {
        _activateCancellationLock();
      }
    });
  }

  void _activateCancellationLock() {
    if (_cancellationLocked) return;
    setState(() {
      _cancellationLocked = true;
      _lockStartTime = DateTime.now();
      _lockSecondsRemaining = _lockDurationSeconds;
    });
    _lockTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      final elapsed = DateTime.now().difference(_lockStartTime!).inSeconds;
      final remaining = _lockDurationSeconds - elapsed;
      if (remaining <= 0) {
        t.cancel();
        if (mounted) {
          setState(() {
            _cancellationLocked = false;
            _lockSecondsRemaining = 0;
          });
        }
      } else {
        setState(() => _lockSecondsRemaining = remaining);
      }
    });
  }

  String get _lockCountdown {
    final m = _lockSecondsRemaining ~/ 60;
    final s = _lockSecondsRemaining % 60;
    return '${m}m ${s.toString().padLeft(2, '0')}s';
  }

  Future<void> _tryCancel() async {
    if (_cancellationLocked) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Cancellation locked for $_lockCountdown')),
      );
      return;
    }
    // If trip already started (passengerOnboard), flag as suspicious
    if (_status == TripStatus.passengerOnboard) {
      await _flagSuspiciousCancellation();
    }
    if (!mounted) return;
    Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CancellationScreen(rideId: widget.ride.id),
        ));
  }

  Future<void> _flagSuspiciousCancellation() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    // SECURITY: Clients cannot write to fraud_flags or admin_alerts directly
    // (Firestore rules block it). Instead write a cancellation record with
    // in_progress=true — the onSuspiciousCancellation Cloud Function picks
    // this up and increments fraud_flags via Admin SDK.
    try {
      await FirebaseFirestore.instance.collection('cancellations').add({
        'ride_id': widget.ride.id,
        'driver_id': uid,
        'reason': 'cancelled_in_progress',
        'in_progress': true, // signals Cloud Function to flag as suspicious
        'cancelled_at': DateTime.now().toIso8601String(),
      });
    } catch (e, s) {
      await LoggerService.error('ActiveTrip', 'flag_cancellation_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s);
    }
  }

  Future<void> _callPassenger() async {
    final uri = Uri.parse('tel:${widget.passengerPhone}');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _triggerSOS() async {
    final cs = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: cs.card,
        title: const Text('Emergency SOS'),
        content: const Text('Send your location to emergency contacts?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: cs.appRed),
            child: const Text('Send SOS'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      const msg =
          'EMERGENCY! Driver needs help. Location: https://maps.google.com/?q=6.5244,3.3792';
      final uri =
          Uri.parse('sms:+2348012345678?body=${Uri.encodeComponent(msg)}');
      if (await canLaunchUrl(uri)) await launchUrl(uri);
    }
  }

  void _onActionButton() {
    if (_status == TripStatus.toPickup) {
      setState(() => _status = TripStatus.passengerOnboard);
    } else {
      _positionSub?.cancel();
      _lockTimer?.cancel();
      final duration = DateTime.now().difference(_startTime);
      Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => TripSummaryScreen(
              ride: widget.ride,
              passengerName: widget.passengerName,
              duration: duration,
            ),
          ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pickup = widget.ride.pickupLocation.split('|')[0];
    final dest = widget.ride.destination.split('|')[0];

    return Scaffold(
      body: Stack(
        children: [
          kIsWeb
              ? Container(
                  color: cs.surface,
                  child: Center(
                      child: Icon(Icons.map_outlined,
                          color: cs.primary, size: 64)))
              : const GoogleMap(
                  initialCameraPosition:
                      CameraPosition(target: LatLng(6.5244, 3.3792), zoom: 14)),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    IconButton(
                      onPressed: _tryCancel,
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      style: IconButton.styleFrom(backgroundColor: cs.card),
                    ),
                    if (_cancellationLocked) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                          color: cs.appOrange.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                              color: cs.appOrange.withValues(alpha: 0.4)),
                        ),
                        child: Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(Icons.lock_clock, color: cs.appOrange, size: 14),
                          const SizedBox(width: 4),
                          Text(_lockCountdown,
                              style: TextStyle(
                                  color: cs.appOrange,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600)),
                        ]),
                      ),
                    ],
                    const Spacer(),
                    IconButton(
                      onPressed: _triggerSOS,
                      icon: const Icon(Icons.emergency, color: Colors.white),
                      style: IconButton.styleFrom(backgroundColor: cs.appRed),
                    ),
                  ]),
                ),
                const Spacer(),
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                      color: cs.card, borderRadius: BorderRadius.circular(20)),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _status == TripStatus.toPickup
                                    ? 'Heading to pickup'
                                    : 'Passenger onboard',
                                style: const TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.bold),
                              ),
                              Text('₦${widget.ride.fare.toStringAsFixed(0)}',
                                  style: TextStyle(
                                      color: cs.appAccent,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold)),
                            ]),
                        const SizedBox(height: 4),
                        Text(widget.passengerName,
                            style: TextStyle(
                                color: cs.textSecondary, fontSize: 13)),
                        Divider(height: 20, color: cs.border),
                        Row(children: [
                          Icon(Icons.circle, color: cs.primary, size: 10),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(pickup,
                                  style: const TextStyle(fontSize: 13),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis)),
                        ]),
                        const SizedBox(height: 6),
                        Row(children: [
                          Icon(Icons.square_rounded,
                              color: cs.appAccent, size: 10),
                          const SizedBox(width: 8),
                          Expanded(
                              child: Text(dest,
                                  style: const TextStyle(fontSize: 13),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis)),
                        ]),
                        const SizedBox(height: 16),
                        Row(children: [
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _onActionButton,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _status == TripStatus.toPickup
                                    ? cs.primary
                                    : AppTheme.accent,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                              ),
                              child: Text(
                                _status == TripStatus.toPickup
                                    ? 'Arrived at Pickup'
                                    : 'End Trip',
                                style: TextStyle(
                                  color: _status == TripStatus.toPickup
                                      ? Colors.white
                                      : Colors.black,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          IconButton(
                            onPressed: _callPassenger,
                            icon: const Icon(Icons.phone, color: Colors.white),
                            style: IconButton.styleFrom(
                                backgroundColor: cs.primary,
                                padding: const EdgeInsets.all(12)),
                          ),
                        ]),
                      ]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
