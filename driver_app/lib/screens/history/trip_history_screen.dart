import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../widgets/app_back_button.dart';
import 'package:shared/shared.dart' hide AppTheme;
import '../../services/driver_ride_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/skeletons.dart';

class TripHistoryScreen extends StatefulWidget {
  const TripHistoryScreen({super.key});

  @override
  State<TripHistoryScreen> createState() => _TripHistoryScreenState();
}

class _TripHistoryScreenState extends State<TripHistoryScreen> {
  final _rideService = DriverRideService();
  List<RideModel> _all = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final rides = await _rideService.getCompletedRides();
      if (mounted) {
        setState(() {
          _all = rides;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: RefreshIndicator(
                  color: AppTheme.green,
                  onRefresh: _load,
                  child: _loading
                      ? const DriverHistoryScreenSkeleton()
                      : _all.isEmpty
                          ? ListView(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                              children: [
                                  Text('Trip History',
                                      style: GoogleFonts.plusJakartaSans(
                                          color: text,
                                          fontSize: 28,
                                          fontWeight: FontWeight.w800)),
                                  SizedBox(
                                      height: 320,
                                      child: Center(
                                          child: Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                            Icon(Icons.history,
                                                size: 56,
                                                color: glass.textSecondary
                                                    .withValues(alpha: 0.3)),
                                            const SizedBox(height: 12),
                                            Text('No trips yet',
                                                style: GoogleFonts.plusJakartaSans(
                                                    color: text,
                                                    fontSize: 18,
                                                    fontWeight: FontWeight.w800)),
                                            const SizedBox(height: 5),
                                            Text(
                                                'Complete your first trip to see history here',
                                                style: GoogleFonts.plusJakartaSans(
                                                    color: glass.textSecondary,
                                                    fontSize: 13)),
                                          ]))),
                                ])
                          : ListView.builder(
                              physics: const AlwaysScrollableScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
                              itemCount: _all.length + 1,
                              itemBuilder: (_, index) {
                                if (index == 0) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 18),
                                    child: Text('Trip History',
                                        style: GoogleFonts.plusJakartaSans(
                                            color: text,
                                            fontSize: 28,
                                            fontWeight: FontWeight.w800)),
                                  );
                                }
                                return _TripTile(ride: _all[index - 1]);
                              },
                            ),
                ),
              ),
            ),
            const Positioned(top: 8, left: 8, child: AppBackButton()),
          ],
        ),
      ),
    );
  }
}

class _TripTile extends StatelessWidget {
  final RideModel ride;
  const _TripTile({required this.ride});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    final pickup = ride.pickupLocation.split('|')[0];
    final dest = ride.destination.split('|')[0];
    final earning = ride.fare * (1 - AppConstants.commissionPercent);
    final date =
        '${ride.createdAt.day}/${ride.createdAt.month}/${ride.createdAt.year}';
    final completed = ride.status == RideStatus.completed;
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _Badge(
              label: ride.rideType.name.toUpperCase(),
              color: Theme.of(context).colorScheme.primary),
          const Spacer(),
          Text(date,
              style: GoogleFonts.plusJakartaSans(
                  color: glass.textSecondary, fontSize: 11)),
        ]),
        const SizedBox(height: 10),
        Text(pickup,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
                color: text, fontSize: 14, fontWeight: FontWeight.w700)),
        Padding(
            padding: const EdgeInsets.only(left: 5, top: 3, bottom: 3),
            child: Container(width: 1, height: 12, color: glass.glassBorder)),
        Text(dest,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
                color: text, fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 12),
        Row(children: [
          Text('₦${earning.toStringAsFixed(0)}',
              style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.green,
                  fontSize: 16,
                  fontWeight: FontWeight.w800)),
          const SizedBox(width: 10),
          _Badge(
              label: completed ? 'COMPLETED' : 'CANCELLED',
              color: completed ? AppTheme.green : AppTheme.danger),
          const SizedBox(width: 8),
          _Badge(label: 'CASH', color: AppTheme.amber),
        ]),
      ]),
    );
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(50),
          border: Border.all(color: color.withValues(alpha: 0.34))),
      child: Text(label,
          style: GoogleFonts.plusJakartaSans(
              color: color, fontSize: 10, fontWeight: FontWeight.w800)));
}
