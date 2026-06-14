import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import '../services/auth_service.dart';
import '../services/ride_service.dart';
import '../widgets/skeletons.dart';

const _amber = Color(0xFFF5A623);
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF0A0A0F) : const Color(0xFFF0F2F8);
    final cardColor = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.white.withValues(alpha: 0.70);
    final textPrimary = isDark ? Colors.white : const Color(0xFF0D0D1A);
    final textSecondary = isDark
        ? Colors.white.withValues(alpha: 0.55)
        : const Color(0xFF0D0D1A).withValues(alpha: 0.55);

    return Scaffold(
      backgroundColor: bgColor,
      body: SafeArea(
        child: _isLoading
            ? const ActivityScreenSkeleton()
            : Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Activity',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Your recent trips and payments',
                      style: TextStyle(color: textSecondary, fontSize: 14),
                    ),
                    const SizedBox(height: 22),
                    Expanded(
                      child: (_rides == null || _rides!.isEmpty)
                          ? _buildEmpty(cardColor, textPrimary, textSecondary)
                          : RefreshIndicator(
                              onRefresh: _load,
                              color: _amber,
                              backgroundColor: cardColor,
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

  Widget _buildEmpty(Color cardColor, Color textPrimary, Color textSecondary) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: cardColor,
            child:
                Icon(Icons.receipt_long_outlined, color: textPrimary, size: 38),
          ),
          const SizedBox(height: 20),
          Text(
            'No activity yet',
            style: TextStyle(
              color: textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Your ride history will appear here',
            style: TextStyle(color: textSecondary, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _RideCard extends StatelessWidget {
  final RideModel ride;

  const _RideCard({required this.ride});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark
        ? Colors.white.withValues(alpha: 0.06)
        : Colors.white.withValues(alpha: 0.70);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : Colors.white.withValues(alpha: 0.85);
    final textPrimary = isDark ? Colors.white : const Color(0xFF0D0D1A);
    final textSecondary = isDark
        ? Colors.white.withValues(alpha: 0.55)
        : const Color(0xFF0D0D1A).withValues(alpha: 0.55);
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
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(vehicleIcon, color: textPrimary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  ride.rideType.name.toUpperCase(),
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Text(date, style: TextStyle(color: textSecondary, fontSize: 12)),
            ],
          ),
          const SizedBox(height: 14),
          _RouteLine(
            pickup: pickup,
            destination: dest,
            textPrimary: textPrimary,
            textSecondary: textSecondary,
            dividerColor: borderColor,
          ),
          Divider(height: 24, color: borderColor),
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
                style: TextStyle(
                  color: textPrimary,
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
  final Color textPrimary;
  final Color textSecondary;
  final Color dividerColor;

  const _RouteLine({
    required this.pickup,
    required this.destination,
    required this.textPrimary,
    required this.textSecondary,
    required this.dividerColor,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          left: 4,
          top: 18,
          bottom: 18,
          child: Container(width: 1, color: dividerColor),
        ),
        Column(
          children: [
            _RouteRow(color: _success, text: pickup, textColor: textPrimary),
            const SizedBox(height: 10),
            _RouteRow(
                color: textSecondary,
                text: destination,
                textColor: textPrimary),
          ],
        ),
      ],
    );
  }
}

class _RouteRow extends StatelessWidget {
  final Color color;
  final String text;
  final Color textColor;

  const _RouteRow(
      {required this.color, required this.text, required this.textColor});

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
            style: TextStyle(color: textColor, fontSize: 13),
          ),
        ),
      ],
    );
  }
}
