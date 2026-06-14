import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared/shared.dart' hide AppTheme;
import 'package:url_launcher/url_launcher.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_back_button.dart';
import '../../widgets/glass_card.dart';
import 'cancellation_screen.dart';
import 'trip_summary_screen.dart';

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
  String _status = 'accepted';
  String? _passengerPhone;
  final _startTime = DateTime.now();
  bool _cancellationLocked = false;
  DateTime? _lockStartTime;
  Timer? _lockTimer;
  int _lockSecondsRemaining = 0;
  static const _lockDurationSeconds = 300;
  static const _lockDistanceMeters = 100.0;
  StreamSubscription<Position>? _positionSub;
  DateTime? _lastLocationWrite;

  @override
  void initState() {
    super.initState();
    _status = _initialStatus();
    _startProximityWatch();
    _loadPassengerPhone();
  }

  @override
  void dispose() {
    _lockTimer?.cancel();
    _positionSub?.cancel();
    super.dispose();
  }

  String _initialStatus() {
    return switch (widget.ride.status) {
      RideStatus.accepted => 'accepted',
      RideStatus.ongoing => 'in_progress',
      RideStatus.completed => 'completed',
      RideStatus.cancelled => 'cancelled',
      _ => 'accepted',
    };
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

      // Write driver location to Firestore max once every 5 seconds
      final now = DateTime.now();
      if (_lastLocationWrite == null ||
          now.difference(_lastLocationWrite!).inSeconds >= 5) {
        _lastLocationWrite = now;
        FirebaseFirestore.instance
            .collection('rides')
            .doc(widget.ride.id)
            .update({
          'driverLocation': {
            'lat': pos.latitude,
            'lng': pos.longitude,
            'updatedAt': FieldValue.serverTimestamp(),
          },
        }).catchError((_) {});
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
    if (_status == 'in_progress') {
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
          userId: uid, errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
    }
  }

  Future<void> _loadPassengerPhone() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.ride.userId)
          .get();
      final phone = (doc.data()?['phone'] as String?)?.trim();
      if (!mounted) return;
      setState(() => _passengerPhone = (phone == null || phone.isEmpty) ? null : phone);
    } catch (_) {
      if (mounted) setState(() => _passengerPhone = null);
    }
  }

  Future<void> _callPassenger() async {
    final passengerPhone = _passengerPhone;
    if (passengerPhone == null) return;
    final uri = Uri.parse('tel:$passengerPhone');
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
      final sosPhone = _passengerPhone ?? '+2348012345678';
      final uri =
          Uri.parse('sms:$sosPhone?body=${Uri.encodeComponent(msg)}');
      if (await canLaunchUrl(uri)) await launchUrl(uri);
    }
  }

  Future<bool> _updateRideDocument(
    String status, {
    Map<String, dynamic> extra = const {},
  }) async {
    try {
      await FirebaseFirestore.instance
          .collection('rides')
          .doc(widget.ride.id)
          .update({
        'status': status,
        ...extra,
      });
      if (mounted) setState(() => _status = status);
      return true;
    } catch (e, s) {
      await LoggerService.error('ActiveTrip', 'status_update_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Something went wrong. Please try again.')),
        );
      }
      return false;
    }
  }

  Future<void> _onActionButton() async {
    if (_status == 'accepted') {
      await _updateRideDocument('arrived');
      return;
    }

    if (_status == 'arrived') {
      await _updateRideDocument('in_progress', extra: {
        'started_at': DateTime.now().toIso8601String(),
      });
      return;
    }

    if (_status == 'in_progress') {
      final updated = await _updateRideDocument('completed', extra: {
        'completed_at': DateTime.now().toIso8601String(),
      });
      if (!updated) return;
      _positionSub?.cancel();
      _lockTimer?.cancel();
      final duration = DateTime.now().difference(_startTime);
      if (!mounted) return;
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
      'accepted' => 'Trip Accepted',
      'arrived' => "You've Arrived!",
      'in_progress' => 'Trip in Progress',
      _ => 'Trip Accepted',
    };
    final button = switch (_status) {
      'accepted' => "I've Arrived",
      'arrived' => 'Start Trip',
      'in_progress' => 'Complete Trip',
      _ => "I've Arrived",
    };
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              AppBackButton(onPressed: _tryCancel),
              const Spacer(),
              IconButton(
                  onPressed: _triggerSOS,
                  icon: const Icon(Icons.emergency, color: AppTheme.danger)),
            ]),
            const SizedBox(height: 8),
            Text(title,
                style: GoogleFonts.plusJakartaSans(
                    color: _status == 'arrived' ? text : AppTheme.green,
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
            if (_status == 'accepted')
              _AddressCard(
                  label: 'Pickup address',
                  address: pickup,
                  dotColor: AppTheme.green,
                  pulsing: true),
            if (_status == 'arrived')
              GlassCard(
                  borderRadius: 20,
                  padding: const EdgeInsets.all(18),
                  child: Row(children: [
                    const _PulsingDot(color: AppTheme.amber, size: 10),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text('Waiting for customer...',
                            style: GoogleFonts.plusJakartaSans(
                                color: text,
                                fontSize: 16,
                                fontWeight: FontWeight.w800)))
                  ])),
            if (_status == 'in_progress')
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
              if (_passengerPhone != null) ...[
                const SizedBox(width: 10),
                IconButton(
                    onPressed: _callPassenger,
                    style: IconButton.styleFrom(
                        backgroundColor: AppTheme.green,
                        foregroundColor: Colors.black),
                    icon: const Icon(Icons.phone)),
              ],
            ]),
            if (_status == 'arrived') ...[
              const SizedBox(height: 10),
              Text('Waiting for passenger...',
                  style: GoogleFonts.plusJakartaSans(
                      color: AppTheme.amber,
                      fontSize: 13,
                      fontWeight: FontWeight.w800)),
            ],
          ]),
        ),
      ),
    );
  }
}

class _PulsingDot extends StatefulWidget {
  final Color color;
  final double size;

  const _PulsingDot({required this.color, required this.size});

  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.78, end: 1.2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scale,
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: widget.color.withValues(alpha: 0.5),
              blurRadius: 10,
              spreadRadius: 1,
            ),
          ],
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
        pulsing
            ? _PulsingDot(color: dotColor, size: 12)
            : Container(
                width: 12,
                height: 12,
                decoration:
                    BoxDecoration(color: dotColor, shape: BoxShape.circle)),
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
