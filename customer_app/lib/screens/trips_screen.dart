import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import '../services/auth_service.dart';
import '../services/ride_service.dart';

const _bg = Color(0xFF000000);
const _surface = Color(0xFF1C1C1C);
const _surface2 = Color(0xFF2C2C2C);
const _amber = Color(0xFFF5A623);
const _textPrimary = Color(0xFFFFFFFF);
const _textSecondary = Color(0xFFAAAAAA);
const _success = Color(0xFF34C759);
const _danger = Color(0xFFFF3B30);

class TripsScreen extends StatefulWidget {
  const TripsScreen({super.key});

  @override
  State<TripsScreen> createState() => _TripsScreenState();
}

class _TripsScreenState extends State<TripsScreen> {
  final _rideService = RideService();
  final _authService = AuthService();
  List<RideModel>? _rides;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) {
      if (mounted) {
        setState(() {
          _rides = [];
          _isLoading = false;
        });
      }
      return;
    }
    final rides = await _rideService.getUserRides(uid);
    if (mounted) {
      setState(() {
        _rides = rides;
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Activity',
                style: TextStyle(
                  color: _textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Your recent trips and payments',
                style: TextStyle(color: _textSecondary, fontSize: 14),
              ),
              const SizedBox(height: 22),
              Expanded(
                child: _isLoading
                    ? const Center(
                        child: CircularProgressIndicator(color: _amber),
                      )
                    : (_rides == null || _rides!.isEmpty)
                        ? _buildEmpty()
                        : RefreshIndicator(
                            onRefresh: _load,
                            color: _amber,
                            backgroundColor: _surface,
                            child: ListView.builder(
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.only(bottom: 24),
                              itemCount: _rides!.length,
                              itemBuilder: (_, i) =>
                                  _RideCard(ride: _rides![i]),
                            ),
                          ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmpty() => const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: _surface,
              child: Icon(Icons.receipt_long_outlined,
                  color: _textPrimary, size: 38),
            ),
            SizedBox(height: 20),
            Text(
              'No activity yet',
              style: TextStyle(
                color: _textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8),
            Text(
              'Your ride history will appear here',
              style: TextStyle(color: _textSecondary, fontSize: 14),
            ),
          ],
        ),
      );
}

class _RideCard extends StatelessWidget {
  final RideModel ride;

  const _RideCard({required this.ride});

  @override
  Widget build(BuildContext context) {
    final pickup = ride.pickupLocation.split('|')[0];
    final dest = ride.destination.split('|')[0];
    final date =
        '${ride.createdAt.day}/${ride.createdAt.month}/${ride.createdAt.year}';
    final statusColor = ride.status == RideStatus.completed
        ? _success
        : ride.status == RideStatus.cancelled
            ? _danger
            : _amber;
    final vehicleIcon = ride.rideType == RideType.car
        ? Icons.directions_car_filled_rounded
        : ride.rideType == RideType.bike
            ? Icons.two_wheeler_rounded
            : Icons.airport_shuttle_rounded;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(vehicleIcon, color: _textPrimary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ride.rideType.name.toUpperCase(),
                  style: const TextStyle(
                    color: _textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(date,
                  style: const TextStyle(color: _textSecondary, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 14),
          _RouteLine(pickup: pickup, destination: dest),
          const Divider(height: 24, color: _surface2),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Text(
                  ride.status.name.toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${AppConstants.currency}${ride.fare.toStringAsFixed(0)}',
                style: const TextStyle(
                  color: _textPrimary,
                  fontSize: 17,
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

class _RouteLine extends StatelessWidget {
  final String pickup;
  final String destination;

  const _RouteLine({required this.pickup, required this.destination});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          left: 4,
          top: 18,
          bottom: 18,
          child: Container(width: 1, color: _surface2),
        ),
        Column(
          children: [
            _RouteRow(color: _success, text: pickup),
            const SizedBox(height: 10),
            _RouteRow(color: _textSecondary, text: destination),
          ],
        ),
      ],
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
            style: const TextStyle(color: _textPrimary, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
