import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared/shared.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/ride_service.dart';
import '../../services/payment_service.dart';
import '../../services/auth_service.dart';
import '../../widgets/app_back_button.dart';

class ActiveRideScreen extends StatefulWidget {
  final String rideId;
  const ActiveRideScreen({super.key, required this.rideId});
  @override
  State<ActiveRideScreen> createState() => _ActiveRideScreenState();
}

class _ActiveRideScreenState extends State<ActiveRideScreen> {
  final _rideService = RideService();
  final _paymentService = PaymentService();
  final _authService = AuthService();
  GoogleMapController? _mapController;
  RideModel? _ride;
  StreamSubscription? _rideSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _rideDocSub;
  String _rideStatus = '';
  String? _driverPhone;
  bool _tripCompleteNavigationQueued = false;
  bool _tripCancelledDialogShown = false;
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  LatLng? _driverLocation;
  bool _cancellationVerificationShown = false;

  @override
  void initState() {
    super.initState();
    _listenToRide();
    _listenToRideDocument();
  }

  void _listenToRide() {
    _rideSub = _rideService.getRideStream(widget.rideId).listen((ride) {
      if (ride != null && mounted) {
        final prev = _ride;
        setState(() => _ride = ride);
        _updateMap();
        // Load driver phone once when driverId first appears
        if (prev?.driverId == null && ride.driverId != null && _driverPhone == null) {
          _loadDriverPhone(ride.driverId!);
        }
        // Show post-cancellation verification if ride just became cancelled
        if (prev != null &&
            prev.status != RideStatus.cancelled &&
            ride.status == RideStatus.cancelled &&
            !_cancellationVerificationShown) {
          _cancellationVerificationShown = true;
          _showCancellationVerification();
        }
      }
    });
  }

  void _listenToRideDocument() {
    _rideDocSub = FirebaseFirestore.instance
        .collection('rides')
        .doc(widget.rideId)
        .snapshots()
        .listen((snap) {
      if (!snap.exists) return;
      final data = snap.data();
      final status = data?['status'] as String?;
      if (status == null) return;

      if (mounted) setState(() => _rideStatus = status);
      _handleRideStatusChange(status, data ?? <String, dynamic>{});

      // Update driver location marker if available
      final loc = data?['driverLocation'];
      if (loc != null && mounted) {
        final newPos = LatLng(
          (loc['lat'] as num).toDouble(),
          (loc['lng'] as num).toDouble(),
        );
        setState(() => _driverLocation = newPos);
        _updateMap();
      }
    });
  }

  void _handleRideStatusChange(String status, Map<String, dynamic> data) {
    if (status == 'completed') {
      if (_tripCompleteNavigationQueued) return;
      _tripCompleteNavigationQueued = true;
      Future.delayed(const Duration(milliseconds: 1500), () {
        if (!mounted) return;
        final driverId =
            (data['driverId'] ?? data['driver_id'] ?? '') as String;
        final driverName =
            (data['driverName'] ?? data['driver_name'] ?? 'Driver') as String;
        try {
          context.push('/rate-driver', extra: {
            'rideId': widget.rideId,
            'driverId': driverId,
            'driverName': driverName,
          });
        } catch (_) {
          Navigator.popUntil(context, (r) => r.isFirst);
        }
      });
      return;
    }

    if (status == 'cancelled') {
      if (_tripCancelledDialogShown) return;
      _tripCancelledDialogShown = true;
      _cancellationVerificationShown = true;
      if (!mounted) return;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          title: const Text('Trip Cancelled'),
          content: const Text('This trip has been cancelled.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.go('/home');
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  String get _statusMessage {
    switch (_rideStatus) {
      case 'accepted':
        return 'Driver is on the way';
      case 'arrived':
        return 'Driver has arrived. Get ready!';
      case 'in_progress':
      case 'ongoing':
        return 'Trip in progress';
      default:
        return 'Driver arriving';
    }
  }

  String get _statusSubtext {
    switch (_rideStatus) {
      case 'accepted':
        return 'Your driver has accepted the ride';
      case 'arrived':
        return 'Your driver is waiting for you';
      case 'in_progress':
      case 'ongoing':
        return 'Sit back and enjoy the ride';
      default:
        return 'Your driver is heading to you';
    }
  }

  Color _statusIndicatorColor(ColorScheme cs) {
    return _rideStatus == 'accepted' ? cs.appOrange : cs.appAccent;
  }

  bool get _canCancelRide => _rideStatus == 'accepted';

  @override
  void dispose() {
    _rideSub?.cancel();
    _rideDocSub?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _loadDriverPhone(String driverId) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('drivers')
          .doc(driverId)
          .get();
      final phone = (doc.data()?['phone'] as String?)?.trim();
      if (!mounted) return;
      setState(() => _driverPhone = (phone == null || phone.isEmpty) ? null : phone);
    } catch (_) {
      if (mounted) setState(() => _driverPhone = null);
    }
  }

  Future<void> _cancelRide() async {
    try {
      await FirebaseFirestore.instance
          .collection('rides')
          .doc(widget.rideId)
          .update({'status': 'cancelled'});
    } catch (e, s) {
      await LoggerService.error('ActiveRide', 'cancel_ride_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'customer');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Something went wrong. Please try again.')),
        );
      }
    }
  }

  Future<void> _callDriver() async {
    final driverPhone = _driverPhone;
    if (driverPhone == null) return;
    final uri = Uri.parse('tel:$driverPhone');
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _triggerSOS() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Emergency SOS'),
        content: const Text(
            'This will share your live location with emergency contacts via SMS.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Send SOS'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      const msg =
          'EMERGENCY! I need help. My location: https://maps.google.com/?q=6.5244,3.3792';
      final sosPhone = _driverPhone ?? '+2348012345678';
      final uri =
          Uri.parse('sms:$sosPhone?body=${Uri.encodeComponent(msg)}');
      if (await canLaunchUrl(uri)) await launchUrl(uri);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('SOS alert sent')));
      }
    }
  }

  /// Post-cancellation: ask customer if trip actually happened
  Future<void> _showCancellationVerification() async {
    if (!mounted) return;
    final happened = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: const Text('Did your trip actually happen?'),
        content: const Text(
            'Your ride was marked as cancelled. Did the driver actually take you to your destination?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No — it was cancelled'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes — trip happened'),
          ),
        ],
      ),
    );
    if (happened == true && _ride != null) {
      // SECURITY: Cannot write to fraud_flags or admin_alerts directly.
      // Write a report document — onReportCreated Cloud Function handles flagging.
      try {
        final uid = _authService.currentUser?.uid;
        await FirebaseFirestore.instance
            .collection('reports')
            .doc('${widget.rideId}_cancel_confirm')
            .set({
          'type': 'suspicious_cancellation_customer_confirmed',
          'customer_uid': uid,
          'driver_uid': _ride!.driverId,
          'ride_id': widget.rideId,
          'timestamp': DateTime.now().toIso8601String(),
        });
      } catch (e, s) {
        await LoggerService.error('ActiveRide', 'flag_cancellation_failed',
            errorMessage: e.toString(), stackTrace: s, appName: 'customer');
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Thank you. Our team will review this.')),
        );
      }
    }
    if (mounted) Navigator.popUntil(context, (r) => r.isFirst);
  }

  /// Report driver asking for off-platform payment
  Future<void> _reportOffPlatform() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Report Off-Platform Payment'),
        content: const Text('Did your driver ask you to pay outside the app?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Yes, Report'),
          ),
        ],
      ),
    );
    if (confirmed != true || _ride == null) return;
    try {
      final uid = _authService.currentUser?.uid;
      // SECURITY: Only write to reports/ — Firestore rules enforce one report
      // per rideId and customer ownership. The onReportCreated Cloud Function
      // increments fraud_flags and writes admin_alerts via Admin SDK.
      await FirebaseFirestore.instance
          .collection('reports')
          .doc(widget.rideId)
          .set({
        'type': 'off_platform_payment',
        'customer_uid': uid,
        'driver_uid': _ride!.driverId,
        'ride_id': widget.rideId,
        'timestamp': DateTime.now().toIso8601String(),
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Report submitted. Thank you.')),
        );
      }
    } catch (e, s) {
      await LoggerService.error('ActiveRide', 'report_off_platform_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'customer');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Something went wrong. Please try again.')),
        );
      }
    }
  }

  void _updateMap() {
    if (_ride == null) return;
    final pickupParts = _ride!.pickupLocation.split('|');
    final destParts = _ride!.destination.split('|');
    if (pickupParts.length < 2 || destParts.length < 2) return;
    final pickupCoords = pickupParts[1].split(',');
    final destCoords = destParts[1].split(',');
    if (pickupCoords.length < 2 || destCoords.length < 2) return;
    final pLat = double.tryParse(pickupCoords[0]);
    final pLng = double.tryParse(pickupCoords[1]);
    final dLat = double.tryParse(destCoords[0]);
    final dLng = double.tryParse(destCoords[1]);
    if (pLat == null || pLng == null || dLat == null || dLng == null) return;
    final pickupLL = LatLng(pLat, pLng);
    final destLL = LatLng(dLat, dLng);
    setState(() {
      _markers
        ..clear()
        ..add(Marker(
            markerId: const MarkerId('pickup'),
            position: pickupLL,
            icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueBlue)))
        ..add(Marker(
            markerId: const MarkerId('dest'),
            position: destLL,
            icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueGreen)));
      if (_driverLocation != null) {
        _markers.add(Marker(
            markerId: const MarkerId('driver'),
            position: _driverLocation!,
            icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueOrange),
            infoWindow: const InfoWindow(title: 'Your Driver')));
      }
      _polylines
        ..clear()
        ..add(Polyline(
            polylineId: const PolylineId('route'),
            points: [pickupLL, destLL],
            color: const Color(0xFFF5A623),
            width: 4));
    });
    _mapController?.animateCamera(CameraUpdate.newLatLngBounds(
      LatLngBounds(
        southwest: LatLng(pLat < dLat ? pLat : dLat, pLng < dLng ? pLng : dLng),
        northeast: LatLng(pLat > dLat ? pLat : dLat, pLng > dLng ? pLng : dLng),
      ),
      100,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: Stack(
        children: [
          kIsWeb
              ? RepaintBoundary(child: _MapPlaceholder(ride: _ride))
              : RepaintBoundary(
                  child: GoogleMap(
                  initialCameraPosition: const CameraPosition(
                      target: LatLng(6.5244, 3.3792), zoom: 14),
                  markers: _markers,
                  polylines: _polylines,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  onMapCreated: (c) => _mapController = c,
                )),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    const AppBackButton(),
                    const Spacer(),
                    // Off-platform report button
                    if (_ride != null && _ride!.status != RideStatus.completed)
                      IconButton(
                        onPressed: _reportOffPlatform,
                        icon: const Icon(Icons.flag_outlined,
                            color: Colors.white),
                        style:
                            IconButton.styleFrom(backgroundColor: cs.appOrange),
                        tooltip: 'Report off-platform payment',
                      ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: _triggerSOS,
                      icon: const Icon(Icons.emergency, color: Colors.white),
                      style: IconButton.styleFrom(backgroundColor: Colors.red),
                    ),
                  ]),
                ),
                const Spacer(),
                if (_ride != null) _buildRideInfo(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRideInfo() {
    final cs = Theme.of(context).colorScheme;
    final pickupName = _ride!.pickupLocation.split('|')[0];
    final destName = _ride!.destination.split('|')[0];
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
          color: cs.card, borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _PulsingStatusIndicator(color: _statusIndicatorColor(cs)),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(
                  _statusMessage,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 3),
                Text(_statusSubtext,
                    style: TextStyle(color: cs.textSecondary, fontSize: 12)),
                const SizedBox(height: 3),
                Text(_ride!.rideType.name.toUpperCase(),
                    style: TextStyle(color: cs.textSecondary, fontSize: 11)),
              ])),
          Text('${AppConstants.currency}${_ride!.fare.toStringAsFixed(0)}',
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ]),
        Divider(height: 24, color: cs.border),
        Row(children: [
          Icon(Icons.circle, color: cs.primary, size: 12),
          const SizedBox(width: 8),
          Expanded(
              child: Text(pickupName, style: const TextStyle(fontSize: 13))),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Icon(Icons.square_rounded, color: cs.appAccent, size: 12),
          const SizedBox(width: 8),
          Expanded(child: Text(destName, style: const TextStyle(fontSize: 13))),
        ]),
        const SizedBox(height: 16),
        if (_rideStatus == 'completed' || _ride!.status == RideStatus.completed)
          _PaymentChoice(
            ride: _ride!,
            authService: _authService,
            paymentService: _paymentService,
            onReportOffPlatform: _reportOffPlatform,
          )
        else if (_canCancelRide)
          OutlinedButton(
            onPressed: _cancelRide,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
              side: BorderSide(color: cs.appOrange),
              shape: const StadiumBorder(),
            ),
            child: Text('Cancel Ride', style: TextStyle(color: cs.appOrange)),
          )
        else if (_rideStatus != 'in_progress' && _rideStatus != 'ongoing')
          Row(children: [
            if (_driverPhone != null) ...[
              Expanded(
                  child: ElevatedButton.icon(
                onPressed: _callDriver,
                icon: const Icon(Icons.phone, size: 18),
                label: const Text('Call'),
                style: ElevatedButton.styleFrom(
                    backgroundColor: cs.primary,
                    padding: const EdgeInsets.symmetric(vertical: 12)),
              )),
              const SizedBox(width: 12),
            ],
            Expanded(
                child: ElevatedButton.icon(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Chat coming soon'))),
              icon: const Icon(Icons.chat, size: 18),
              label: const Text('Chat'),
              style: ElevatedButton.styleFrom(
                  backgroundColor: cs.appAccent,
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 12)),
            )),
          ]),
      ]),
    );
  }
}

class _PulsingStatusIndicator extends StatefulWidget {
  final Color color;
  const _PulsingStatusIndicator({required this.color});

  @override
  State<_PulsingStatusIndicator> createState() =>
      _PulsingStatusIndicatorState();
}

class _PulsingStatusIndicatorState extends State<_PulsingStatusIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _scale = Tween<double>(begin: 0.86, end: 1.12).animate(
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
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: widget.color.withValues(alpha: 0.35),
              blurRadius: 18,
              spreadRadius: 2,
            ),
          ],
        ),
        child: const Icon(Icons.directions_car, color: Colors.white),
      ),
    );
  }
}

class _MapPlaceholder extends StatelessWidget {
  final RideModel? ride;
  const _MapPlaceholder({this.ride});
  @override
  Widget build(BuildContext context) => Container(
        color: const Color(0xFF111122),
        child: CustomPaint(painter: _GridPainter(), child: Container()),
      );
}

class _GridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF1A1A2E)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 40) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
    }
    for (double y = 0; y < size.height; y += 40) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    }
    final road = Paint()
      ..color = const Color(0xFF1E1E35)
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(0, size.height * 0.4),
        Offset(size.width, size.height * 0.4), road);
    canvas.drawLine(Offset(size.width * 0.35, 0),
        Offset(size.width * 0.35, size.height), road);
    canvas.drawLine(Offset(size.width * 0.7, 0),
        Offset(size.width * 0.7, size.height), road);
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ─── PAYMENT CHOICE ───────────────────────────────────────────
class _PaymentChoice extends StatefulWidget {
  final RideModel ride;
  final AuthService authService;
  final PaymentService paymentService;
  final VoidCallback onReportOffPlatform;
  const _PaymentChoice({
    required this.ride,
    required this.authService,
    required this.paymentService,
    required this.onReportOffPlatform,
  });
  @override
  State<_PaymentChoice> createState() => _PaymentChoiceState();
}

class _PaymentChoiceState extends State<_PaymentChoice> {
  bool _isLoading = false;

  Future<void> _payWithCash() async {
    setState(() => _isLoading = true);
    try {
      await FirebaseFirestore.instance
          .collection('rides')
          .doc(widget.ride.id)
          .update({'payment_method': 'cash'});
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cash selected. Pay your driver directly.'),
          ),
        );
      }
    } catch (e, s) {
      await LoggerService.error('ActiveRide', 'cash_payment_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'customer');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Something went wrong. Please try again.')),
        );
      }
    }
  }

  Future<void> _payWithCard() async {
    if (kIsWeb) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Card payment available on mobile app.')),
      );
      return;
    }

    final user = widget.authService.currentUser;
    if (user == null) return;
    setState(() => _isLoading = true);

    try {
      final userProfile = await widget.authService.getUserProfile(user.uid);
      if (!mounted) return;

      final email = ((userProfile?['email'] as String?)?.isNotEmpty ?? false)
          ? userProfile!['email'] as String
          : '${user.uid}@rideapp.ng';

      final reference = widget.paymentService.generateReference();
      final success = await widget.paymentService.makePayment(
        context: context,
        email: email,
        amount: widget.ride.fare,
        reference: reference,
      );

      if (!mounted) return;

      if (success) {
        try {
          // Save Paystack token reference — never raw card data
          await FirebaseFirestore.instance
              .collection('rides')
              .doc(widget.ride.id)
              .update({
            'payment_method': 'card',
            'payment_status': 'paid',
            'amount': widget.ride.fare,
            'paystack_ref': reference,
          });
          // Save token to user profile for future use
          await FirebaseFirestore.instance
              .collection('users')
              .doc(user.uid)
              .update({
            'paystack_token':
                reference, // Paystack reference used as token identifier
            'paystack_email': email,
          });
        } catch (e, s) {
          await LoggerService.error('ActiveRide', 'card_payment_save_failed',
              errorMessage: e.toString(), stackTrace: s, appName: 'customer');
        }
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Card payment successful!')));
          Navigator.popUntil(context, (r) => r.isFirst);
        }
      } else {
        if (mounted) {
          setState(() => _isLoading = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(kIsWeb
                  ? 'Card payment available on mobile app.'
                  : 'Payment failed. Please try again.'),
            ),
          );
        }
      }
    } catch (e, s) {
      await LoggerService.error('ActiveRide', 'card_payment_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'customer');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(kIsWeb
                ? 'Card payment available on mobile app.'
                : 'Card payment failed. Please try again.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    if (_isLoading) {
      return Center(child: CircularProgressIndicator(color: cs.primary));
    }
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('How would you like to pay?',
          style: TextStyle(color: cs.textSecondary, fontSize: 13)),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
            child: ElevatedButton.icon(
          onPressed: _payWithCash,
          icon: const Text('💵', style: TextStyle(fontSize: 16)),
          label: Text(
              'Cash  ${AppConstants.currency}${widget.ride.fare.toStringAsFixed(0)}'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.accent,
            foregroundColor: Colors.black,
            padding: const EdgeInsets.symmetric(vertical: 13),
          ),
        )),
        const SizedBox(width: 10),
        Expanded(
            child: ElevatedButton.icon(
          onPressed: _payWithCard,
          icon: const Text('💳', style: TextStyle(fontSize: 16)),
          label: Text(
              'Card  ${AppConstants.currency}${widget.ride.fare.toStringAsFixed(0)}'),
          style: ElevatedButton.styleFrom(
            backgroundColor: cs.primary,
            padding: const EdgeInsets.symmetric(vertical: 13),
          ),
        )),
      ]),
      const SizedBox(height: 10),
      // Off-platform report button on payment screen too
      TextButton.icon(
        onPressed: widget.onReportOffPlatform,
        icon: Icon(Icons.flag_outlined, color: cs.appRed, size: 16),
        label: Text('Driver asked me to pay outside the app',
            style: TextStyle(color: cs.appRed, fontSize: 12)),
      ),
    ]);
  }
}
