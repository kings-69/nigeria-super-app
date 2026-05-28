import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import '../services/auth_service.dart';
import '../services/ride_service.dart';

const _bg = Color(0xFF0D0D1A);
const _surface = Color(0xFF1A1A2E);
const _primary = Color(0xFF6C63FF);
const _accent = Color(0xFF3ECF8E);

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
    // Dev bypass: show empty state if not logged in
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
      appBar: AppBar(
        title: const Text('My Trips',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        backgroundColor: _bg,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: _primary))
          : (_rides == null || _rides!.isEmpty)
              ? _buildEmpty()
              : RefreshIndicator(
                  onRefresh: _load,
                  color: _primary,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _rides!.length,
                    itemBuilder: (_, i) => _RideCard(ride: _rides![i]),
                  ),
                ),
    );
  }

  Widget _buildEmpty() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: _primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.directions_car_outlined,
                  color: _primary, size: 40),
            ),
            const SizedBox(height: 20),
            const Text('No trips yet',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            const Text('Your ride history will appear here',
                style: TextStyle(color: Color(0xFF888888), fontSize: 14)),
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
        ? _accent
        : ride.status == RideStatus.cancelled
            ? Colors.redAccent
            : _primary;
    final vehicleIcon = ride.rideType == RideType.car
        ? '🚗'
        : ride.rideType == RideType.bike
            ? '🏍'
            : '🛺';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF2D2D3D), width: 0.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(children: [
                Text(vehicleIcon, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Text(ride.rideType.name.toUpperCase(),
                    style: const TextStyle(
                        color: _primary,
                        fontSize: 11,
                        fontWeight: FontWeight.bold)),
              ]),
              Row(children: [
                Text(date,
                    style: const TextStyle(
                        color: Color(0xFF888888), fontSize: 11)),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(ride.status.name.toUpperCase(),
                      style: TextStyle(
                          color: statusColor,
                          fontSize: 9,
                          fontWeight: FontWeight.bold)),
                ),
              ]),
            ],
          ),
          const SizedBox(height: 12),
          Row(children: [
            const Icon(Icons.circle, color: _primary, size: 9),
            const SizedBox(width: 8),
            Expanded(
                child: Text(pickup,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis)),
          ]),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child:
                Container(width: 1, height: 14, color: const Color(0xFF2D2D3D)),
          ),
          Row(children: [
            const Icon(Icons.square_rounded, color: _accent, size: 9),
            const SizedBox(width: 8),
            Expanded(
                child: Text(dest,
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis)),
          ]),
          const Divider(height: 20, color: Color(0xFF222233)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('Fare paid',
                  style: TextStyle(color: Color(0xFF888888), fontSize: 12)),
              Text('${AppConstants.currency}${ride.fare.toStringAsFixed(0)}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}
