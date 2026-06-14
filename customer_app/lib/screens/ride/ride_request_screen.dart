import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import '../../services/auth_service.dart';
import '../../services/ride_service.dart';
import '../../widgets/app_back_button.dart';
import 'active_ride_screen.dart';

const _amber = Color(0xFFF5A623);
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
  Timer? _countdownTimer;
  int _secondsLeft = 300; // 5 minutes
  bool _timedOut = false;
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
    _countdownTimer?.cancel();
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

      _startCountdown();

      _rideSub = _rideService.getRideStream(rideId).listen((ride) {
        if (ride != null && mounted) {
          setState(() => _currentRide = ride);

          if (ride.status == RideStatus.accepted ||
              ride.status == RideStatus.ongoing) {
            _countdownTimer?.cancel();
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

          if (ride.status == RideStatus.cancelled && !_timedOut) {
            _countdownTimer?.cancel();
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('No drivers available right now. Please try again.')),
              );
              Navigator.pop(context);
            }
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
    _countdownTimer?.cancel();
    if (_rideId != null) await _rideService.cancelRide(_rideId!);
    if (mounted) Navigator.pop(context);
  }

  void _startCountdown() {
    _countdownTimer?.cancel();
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) { timer.cancel(); return; }
      if (_secondsLeft <= 1) {
        timer.cancel();
        setState(() { _secondsLeft = 0; _timedOut = true; });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No drivers available right now. Please try again.')),
        );
        Navigator.pop(context);
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  bool get _driverFound => _currentRide?.status == RideStatus.accepted;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0A0A0F) : const Color(0xFFF0F2F8);
    final textPrimary = isDark ? Colors.white : const Color(0xFF0D0D1A);
    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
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
                        foregroundColor: textPrimary,
                        side: BorderSide(color: textPrimary, width: 1),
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
            const Positioned(
              top: 8,
              left: 8,
              child: AppBackButton(),
            ),
          ],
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
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'We are checking nearby drivers for your trip.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white.withValues(alpha: 0.55)
                : const Color(0xFF0D0D1A).withValues(alpha: 0.55),
            fontSize: 14,
          ),
        ),
        if (!_isRequesting) ...[
          const SizedBox(height: 16),
          Text(
            '${(_secondsLeft ~/ 60).toString().padLeft(2, '0')}:${(_secondsLeft % 60).toString().padLeft(2, '0')}',
            style: const TextStyle(
              color: _amber,
              fontSize: 22,
              fontWeight: FontWeight.bold,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ],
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
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 28,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Driver found',
          style: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? Colors.white.withValues(alpha: 0.55)
                : const Color(0xFF0D0D1A).withValues(alpha: 0.55),
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 18),
        Text(
          '${AppConstants.currency}${widget.fare.toStringAsFixed(0)}',
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurface,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildRideDetails() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.white.withValues(alpha: 0.70);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : Colors.white.withValues(alpha: 0.85);
    final textPrimary = Theme.of(context).colorScheme.onSurface;
    final textSecondary = isDark
        ? Colors.white.withValues(alpha: 0.55)
        : const Color(0xFF0D0D1A).withValues(alpha: 0.55);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          _RouteRow(color: _success, text: widget.pickupLocation),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(width: 1, height: 18, color: borderColor),
            ),
          ),
          _RouteRow(color: textSecondary, text: widget.destination),
          Divider(height: 26, color: borderColor),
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
                style: TextStyle(
                  color: textPrimary,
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
            style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface, fontSize: 14),
          ),
        ),
      ],
    );
  }
}
