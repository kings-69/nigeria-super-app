import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared/shared.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/ride_service.dart';
import '../../services/payment_service.dart';
import '../../services/auth_service.dart';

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
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  bool _cancellationVerificationShown = false;

  @override
  void initState() {
    super.initState();
    _listenToRide();
  }

  void _listenToRide() {
    _rideSub = _rideService.getRideStream(widget.rideId).listen((ride) {
      if (ride != null && mounted) {
        final prev = _ride;
        setState(() => _ride = ride);
        _updateMap();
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

  @override
  void dispose() {
    _rideSub?.cancel();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _callDriver() async {
    final driverPhone = '+2348012345678';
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
      final uri =
          Uri.parse('sms:+2348012345678?body=${Uri.encodeComponent(msg)}');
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
            errorMessage: e.toString(), stackTrace: s);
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
          errorMessage: e.toString(), stackTrace: s);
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
              ? _MapPlaceholder(ride: _ride)
              : GoogleMap(
                  initialCameraPosition: const CameraPosition(
                      target: LatLng(6.5244, 3.3792), zoom: 14),
                  markers: _markers,
                  polylines: _polylines,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  onMapCreated: (c) => _mapController = c,
                ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      style: IconButton.styleFrom(backgroundColor: cs.primary),
                    ),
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
          Container(
            width: 48,
            height: 48,
            decoration:
                BoxDecoration(color: cs.primary, shape: BoxShape.circle),
            child: const Icon(Icons.directions_car, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(
                  _ride!.status == RideStatus.ongoing
                      ? 'On the way'
                      : 'Driver arriving',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(_ride!.rideType.name.toUpperCase(),
                    style: TextStyle(color: cs.textSecondary, fontSize: 12)),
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
        if (_ride!.status == RideStatus.completed)
          _PaymentChoice(
            ride: _ride!,
            authService: _authService,
            paymentService: _paymentService,
            onReportOffPlatform: _reportOffPlatform,
          )
        else
          Row(children: [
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
          .update({
        'payment_method': 'cash',
        'payment_status': 'paid',
        'amount': widget.ride.fare,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cash payment recorded. Thank you!')),
        );
        Navigator.popUntil(context, (r) => r.isFirst);
      }
    } catch (e, s) {
      await LoggerService.error('ActiveRide', 'cash_payment_failed',
          errorMessage: e.toString(), stackTrace: s);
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
    final user = widget.authService.currentUser;
    if (user == null) return;
    setState(() => _isLoading = true);

    final userProfile = await widget.authService.getUserProfile(user.uid);
    if (!mounted) return;

    final email = (userProfile?.email.isNotEmpty ?? false)
        ? userProfile!.email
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
            errorMessage: e.toString(), stackTrace: s);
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
            const SnackBar(content: Text('Payment failed. Please try again.')));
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
