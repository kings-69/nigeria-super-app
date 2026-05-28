import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import '../../services/auth_service.dart';
import '../../services/ride_service.dart';
import 'active_ride_screen.dart';

class RideRequestScreen extends StatefulWidget {
  final String pickupLocation;
  final double pickupLat;
  final double pickupLng;
  final String destination;
  final double destLat;
  final double destLng;
  final RideType rideType;
  final double fare;

  const RideRequestScreen({
    super.key,
    required this.pickupLocation,
    required this.pickupLat,
    required this.pickupLng,
    required this.destination,
    required this.destLat,
    required this.destLng,
    required this.rideType,
    required this.fare,
  });

  @override
  State<RideRequestScreen> createState() => _RideRequestScreenState();
}

class _RideRequestScreenState extends State<RideRequestScreen> {
  final _rideService = RideService();
  final _authService = AuthService();

  bool _isRequesting = false;
  String? _rideId;
  RideModel? _currentRide;
  StreamSubscription? _rideSub;

  @override
  void dispose() {
    _rideSub?.cancel();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _requestRide();
  }

  Future<void> _requestRide() async {
    setState(() => _isRequesting = true);

    try {
      final userId = _authService.currentUser?.uid;
      if (userId == null) throw Exception('Not logged in');

      final rideId = await _rideService.createRide(
        userId: userId,
        pickupLocation: widget.pickupLocation,
        pickupLat: widget.pickupLat,
        pickupLng: widget.pickupLng,
        destination: widget.destination,
        destLat: widget.destLat,
        destLng: widget.destLng,
        rideType: widget.rideType,
        fare: widget.fare,
      );

      setState(() {
        _rideId = rideId;
        _isRequesting = false;
      });

      // Listen to ride updates
      _rideSub = _rideService.getRideStream(rideId).listen((ride) {
        if (ride != null && mounted) {
          setState(() => _currentRide = ride);

          if (ride.status == RideStatus.accepted ||
              ride.status == RideStatus.ongoing) {
            // Driver accepted - navigate to active ride screen
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => ActiveRideScreen(rideId: rideId),
              ),
            );
          }
        }
      });
    } catch (e) {
      setState(() => _isRequesting = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Something went wrong. Please try again.')),
        );
        Navigator.pop(context);
      }
    }
  }

  Future<void> _cancelRide() async {
    if (_rideId == null) return;

    await _rideService.cancelRide(_rideId!);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Finding Driver'),
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            if (_isRequesting) ...[
              const CircularProgressIndicator(),
              const SizedBox(height: 24),
              const Text(
                'Requesting ride...',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
            ] else if (_currentRide?.status == RideStatus.requested) ...[
              const CircularProgressIndicator(),
              const SizedBox(height: 24),
              const Text(
                'Looking for nearby drivers...',
                style: TextStyle(color: Colors.white, fontSize: 16),
              ),
              const SizedBox(height: 32),
              _buildRideDetails(),
            ] else if (_currentRide?.status == RideStatus.accepted) ...[
              const Icon(Icons.check_circle, color: Colors.green, size: 64),
              const SizedBox(height: 24),
              const Text(
                'Driver Found!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 32),
              _buildRideDetails(),
            ],
            const Spacer(),
            ElevatedButton(
              onPressed: _cancelRide,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
              ),
              child: const Text('Cancel Ride'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRideDetails() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E1E35),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.circle, color: Color(0xFF6C63FF), size: 12),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.pickupLocation,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.square_rounded,
                  color: Color(0xFF3ECF8E), size: 12),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.destination,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: Color(0xFF222233)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.rideType.name.toUpperCase(),
                style: const TextStyle(
                  color: Color(0xFF6C63FF),
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${AppConstants.currency}${widget.fare.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
