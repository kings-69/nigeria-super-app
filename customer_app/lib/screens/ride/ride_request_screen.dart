import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import '../../services/auth_service.dart';
import '../../services/ride_service.dart';
import 'active_ride_screen.dart';

const _bg = Color(0xFF000000);
const _surface = Color(0xFF1C1C1C);
const _surface2 = Color(0xFF2C2C2C);
const _amber = Color(0xFFF5A623);
const _textPrimary = Color(0xFFFFFFFF);
const _textSecondary = Color(0xFFAAAAAA);
const _success = Color(0xFF34C759);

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

class _RideRequestScreenState extends State<RideRequestScreen>
    with SingleTickerProviderStateMixin {
  final _rideService = RideService();
  final _authService = AuthService();

  bool _isRequesting = false;
  String? _rideId;
  RideModel? _currentRide;
  StreamSubscription? _rideSub;
  late final AnimationController _pulseController;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _pulse = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _requestRide();
  }

  @override
  void dispose() {
    _rideSub?.cancel();
    _pulseController.dispose();
    super.dispose();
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

      _rideSub = _rideService.getRideStream(rideId).listen((ride) {
        if (ride != null && mounted) {
          setState(() => _currentRide = ride);

          if (ride.status == RideStatus.accepted ||
              ride.status == RideStatus.ongoing) {
            Future.delayed(const Duration(milliseconds: 700), () {
              if (!mounted) return;
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (context) => ActiveRideScreen(rideId: rideId),
                ),
              );
            });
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
    if (_rideId != null) await _rideService.cancelRide(_rideId!);
    if (mounted) Navigator.pop(context);
  }

  bool get _driverFound => _currentRide?.status == RideStatus.accepted;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
          child: Column(
            children: [
              const SizedBox(height: 24),
              Expanded(
                child: Center(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child:
                        _driverFound ? _buildDriverFound() : _buildSearching(),
                  ),
                ),
              ),
              _buildRideDetails(),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton(
                  onPressed: _cancelRide,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _textPrimary,
                    side: const BorderSide(color: _textPrimary, width: 1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(50),
                    ),
                  ),
                  child: const Text(
                    'Cancel',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSearching() {
    return Column(
      key: const ValueKey('searching'),
      mainAxisSize: MainAxisSize.min,
      children: [
        ScaleTransition(
          scale: _pulse,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 900),
            width: 118,
            height: 118,
            decoration: BoxDecoration(
              color: _amber.withValues(alpha: 0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Container(
                width: 68,
                height: 68,
                decoration: const BoxDecoration(
                  color: _amber,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.directions_car_filled_rounded,
                    color: Colors.black, size: 32),
              ),
            ),
          ),
        ),
        const SizedBox(height: 34),
        Text(
          _isRequesting ? 'Requesting ride...' : 'Finding your driver...',
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'We are checking nearby drivers for your trip.',
          textAlign: TextAlign.center,
          style: TextStyle(color: _textSecondary, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildDriverFound() {
    final driverName =
        _currentRide?.driverId == null ? 'Your driver' : 'Driver assigned';
    return Column(
      key: const ValueKey('found'),
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(Icons.check_circle_rounded, color: _amber, size: 92),
        const SizedBox(height: 24),
        Text(
          driverName,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: _textPrimary,
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Driver found',
          style: TextStyle(color: _textSecondary, fontSize: 14),
        ),
        const SizedBox(height: 18),
        Text(
          '${AppConstants.currency}${widget.fare.toStringAsFixed(0)}',
          style: const TextStyle(
            color: _textPrimary,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildRideDetails() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _RouteRow(color: _success, text: widget.pickupLocation),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(width: 1, height: 18, color: _surface2),
            ),
          ),
          _RouteRow(color: _textSecondary, text: widget.destination),
          const Divider(height: 26, color: _surface2),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                widget.rideType.name.toUpperCase(),
                style: const TextStyle(
                  color: _amber,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                '${AppConstants.currency}${widget.fare.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: _textPrimary,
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

class _RouteRow extends StatelessWidget {
  final Color color;
  final String text;

  const _RouteRow({required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: _textPrimary, fontSize: 14),
          ),
        ),
      ],
    );
  }
}
