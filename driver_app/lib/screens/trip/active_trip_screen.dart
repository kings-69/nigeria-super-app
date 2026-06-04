import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared/shared.dart' hide AppTheme;
import 'package:url_launcher/url_launcher.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import 'cancellation_screen.dart';
import 'trip_summary_screen.dart';

enum TripStatus { toPickup, arrived, passengerOnboard }

class ActiveTripScreen extends StatefulWidget {
  final RideModel ride;
  final String passengerName;
  final String passengerPhone;

  const ActiveTripScreen(
      {super.key,
      required this.ride,
      required this.passengerName,
      required this.passengerPhone});

  @override
  State<ActiveTripScreen> createState() => _ActiveTripScreenState();
}

class _ActiveTripScreenState extends State<ActiveTripScreen> {
  TripStatus _status = TripStatus.toPickup;
  final _startTime = DateTime.now();
  bool _cancellationLocked = false;
  DateTime? _lockStartTime;
  Timer? _lockTimer;
  int _lockSecondsRemaining = 0;
  static const _lockDurationSeconds = 300;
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

  void _startProximityWatch() {
    final pickupParts = widget.ride.pickupLocation.split('|');
    if (pickupParts.length < 2) return;
    final coords = pickupParts[1].split(',');
    if (coords.length < 2) return;
    final pickupLat = double.tryParse(coords[0]);
    final pickupLng = double.tryParse(coords[1]);
    if (pickupLat == null || pickupLng == null) return;
    _positionSub = Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.high, distanceFilter: 10))
        .listen((pos) {
      if (_cancellationLocked) return;
      final dist = Geolocator.distanceBetween(
          pos.latitude, pos.longitude, pickupLat, pickupLng);
      if (dist <= _lockDistanceMeters) _activateCancellationLock();
    });
  }

  void _activateCancellationLock() {
    if (_cancellationLocked) return;
    setState(() {
      _cancellationLocked = true;
      _lockStartTime = DateTime.now();
      _lockSecondsRemaining = _lockDurationSeconds;
    });
    _lockTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      final elapsed = DateTime.now().difference(_lockStartTime!).inSeconds;
      final remaining = _lockDurationSeconds - elapsed;
      if (remaining <= 0) {
        timer.cancel();
        setState(() {
          _cancellationLocked = false;
          _lockSecondsRemaining = 0;
        });
      } else {
        setState(() => _lockSecondsRemaining = remaining);
      }
    });
  }

  String get _lockCountdown {
    final minutes = _lockSecondsRemaining ~/ 60;
    final seconds = _lockSecondsRemaining % 60;
    return '${minutes}m ${seconds.toString().padLeft(2, '0')}s';
  }

  Future<void> _tryCancel() async {
    if (_cancellationLocked) {
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Cancellation locked for $_lockCountdown')));
      return;
    }
    if (_status == TripStatus.passengerOnboard) {
      await _flagSuspiciousCancellation();
    }
    if (!mounted) {
      return;
    }
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => CancellationScreen(rideId: widget.ride.id)));
  }

  Future<void> _flagSuspiciousCancellation() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance.collection('cancellations').add({
        'ride_id': widget.ride.id,
        'driver_id': uid,
        'reason': 'cancelled_in_progress',
        'in_progress': true,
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
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (_) => AlertDialog(
                title: const Text('Emergency SOS'),
                content:
                    const Text('Send your location to emergency contacts?'),
                actions: [
                  TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel')),
                  ElevatedButton(
                      onPressed: () => Navigator.pop(context, true),
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.danger),
                      child: const Text('Send SOS')),
                ]));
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
      setState(() => _status = TripStatus.arrived);
    } else if (_status == TripStatus.arrived) {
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
                  duration: duration)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    final pickup = widget.ride.pickupLocation.split('|')[0];
    final dest = widget.ride.destination.split('|')[0];
    final title = switch (_status) {
      TripStatus.toPickup => 'Trip Accepted',
      TripStatus.arrived => "You've Arrived!",
      TripStatus.passengerOnboard => 'Trip in Progress',
    };
    final button = switch (_status) {
      TripStatus.toPickup => "I've Arrived",
      TripStatus.arrived => 'Start Trip',
      TripStatus.passengerOnboard => 'Complete Trip',
    };
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              IconButton(
                  onPressed: _tryCancel,
                  icon: Icon(Icons.arrow_back_ios_new, color: text, size: 20)),
              const Spacer(),
              IconButton(
                  onPressed: _triggerSOS,
                  icon: const Icon(Icons.emergency, color: AppTheme.danger)),
            ]),
            const SizedBox(height: 8),
            Text(title,
                style: GoogleFonts.plusJakartaSans(
                    color:
                        _status == TripStatus.arrived ? text : AppTheme.green,
                    fontSize: 22,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            if (_cancellationLocked)
              GlassCard(
                  borderRadius: 50,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Icon(Icons.lock_clock, color: AppTheme.amber, size: 14),
                    const SizedBox(width: 6),
                    Text(_lockCountdown,
                        style: GoogleFonts.plusJakartaSans(
                            color: AppTheme.amber, fontWeight: FontWeight.w800))
                  ])),
            const SizedBox(height: 12),
            if (_status == TripStatus.toPickup)
              _AddressCard(
                  label: 'Pickup address',
                  address: pickup,
                  dotColor: AppTheme.green,
                  pulsing: true),
            if (_status == TripStatus.arrived)
              GlassCard(
                  borderRadius: 20,
                  padding: const EdgeInsets.all(18),
                  child: Row(children: [
                    Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                            color: AppTheme.amber,
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                  color: AppTheme.amber.withValues(alpha: 0.5),
                                  blurRadius: 10)
                            ])),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text('Waiting for customer...',
                            style: GoogleFonts.plusJakartaSans(
                                color: text,
                                fontSize: 16,
                                fontWeight: FontWeight.w800)))
                  ])),
            if (_status == TripStatus.passengerOnboard)
              _ProgressCard(dest: dest, fare: widget.ride.fare),
            const SizedBox(height: 14),
            GlassCard(
                borderRadius: 20,
                padding: EdgeInsets.zero,
                height: 200,
                child: Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.map_outlined,
                      size: 48, color: glass.textSecondary),
                  const SizedBox(height: 8),
                  Text('Map coming soon',
                      style: GoogleFonts.plusJakartaSans(
                          color: glass.textSecondary, fontSize: 13))
                ]))),
            const SizedBox(height: 18),
            Row(children: [
              Expanded(
                  child: ElevatedButton(
                      onPressed: _onActionButton,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.green,
                          foregroundColor: Colors.black,
                          minimumSize: const Size.fromHeight(56),
                          shape: const StadiumBorder()),
                      child: Text(button,
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 15, fontWeight: FontWeight.w800)))),
              const SizedBox(width: 10),
              IconButton(
                  onPressed: _callPassenger,
                  style: IconButton.styleFrom(
                      backgroundColor: AppTheme.green,
                      foregroundColor: Colors.black),
                  icon: const Icon(Icons.phone)),
            ]),
          ]),
        ),
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  final String label;
  final String address;
  final Color dotColor;
  final bool pulsing;
  const _AddressCard(
      {required this.label,
      required this.address,
      required this.dotColor,
      this.pulsing = false});
  @override
  Widget build(BuildContext context) => GlassCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(18),
      child: Row(children: [
        Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
                boxShadow: pulsing
                    ? [
                        BoxShadow(
                            color: dotColor.withValues(alpha: 0.5),
                            blurRadius: 10)
                      ]
                    : null)),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: GoogleFonts.plusJakartaSans(
                  color:
                      Theme.of(context).extension<GlassTheme>()!.textSecondary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(address,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 15, fontWeight: FontWeight.w800)),
        ])),
      ]));
}

class _ProgressCard extends StatelessWidget {
  final String dest;
  final double fare;
  const _ProgressCard({required this.dest, required this.fare});
  @override
  Widget build(BuildContext context) => GlassCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _AddressCard(
            label: 'Dropoff address',
            address: dest,
            dotColor: Theme.of(context).extension<GlassTheme>()!.textSecondary),
        const SizedBox(height: 12),
        Text('₦${fare.toStringAsFixed(0)}',
            style: GoogleFonts.plusJakartaSans(
                color: AppTheme.green,
                fontSize: 28,
                fontWeight: FontWeight.w800)),
      ]));
}
