import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import '../../services/driver_ride_service.dart';

class TripHistoryScreen extends StatefulWidget {
  const TripHistoryScreen({super.key});
  @override
  State<TripHistoryScreen> createState() => _TripHistoryScreenState();
}

class _TripHistoryScreenState extends State<TripHistoryScreen> {
  final _rideService = DriverRideService();
  List<RideModel> _all = [];
  String _filter = 'All';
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

  List<RideModel> get _filtered {
    if (_filter == 'Rides') {
      return _all.where((r) => r.rideType != RideType.keke).toList();
    }
    return _all;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
          title: const Text('Trip History'), automaticallyImplyLeading: false),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(
                    children: ['All', 'Rides', 'Delivery']
                        .map((f) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(f),
                                selected: _filter == f,
                                onSelected: (_) => setState(() => _filter = f),
                                selectedColor:
                                    cs.primary.withValues(alpha: 0.2),
                                checkmarkColor: cs.primary,
                                labelStyle: TextStyle(
                                    color: _filter == f
                                        ? cs.primary
                                        : cs.textSecondary),
                                backgroundColor: cs.card,
                                side: BorderSide(
                                    color:
                                        _filter == f ? cs.primary : cs.border,
                                    width: 0.5),
                              ),
                            ))
                        .toList(),
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: AppTheme.primary,
                    onRefresh: _load,
                    child: _loading
                        ? ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            children: const [
                              SizedBox(
                                height: 280,
                                child:
                                    Center(child: CircularProgressIndicator()),
                              ),
                            ],
                          )
                        : _filtered.isEmpty
                            ? ListView(
                                physics: const AlwaysScrollableScrollPhysics(),
                                children: [
                                  SizedBox(
                                    height: 280,
                                    child: Center(
                                      child: Text('No trips yet',
                                          style: TextStyle(
                                              color: cs.textSecondary)),
                                    ),
                                  ),
                                ],
                              )
                            : ListView.builder(
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.all(16),
                                itemCount: _filtered.length,
                                itemBuilder: (_, i) =>
                                    _TripTile(ride: _filtered[i]),
                              ),
                  ),
                ),
              ],
            ),
          ),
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
    final cs = Theme.of(context).colorScheme;
    final dest = ride.destination.split('|')[0];
    final earning = ride.fare * (1 - AppConstants.commissionPercent);
    final date =
        '${ride.createdAt.day}/${ride.createdAt.month}/${ride.createdAt.year}';
    final icon = ride.rideType == RideType.car
        ? '🚗'
        : ride.rideType == RideType.bike
            ? '🏍'
            : '🛺';

    return GestureDetector(
      onTap: () => showModalBottomSheet(
        context: context,
        backgroundColor: cs.card,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
        builder: (_) => _TripDetail(ride: ride),
      ),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cs.card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: cs.border, width: 0.5),
        ),
        child: Row(children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 12),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(dest,
                    style: const TextStyle(fontSize: 13),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                Text(date,
                    style: TextStyle(color: cs.textSecondary, fontSize: 11)),
              ])),
          Text('₦${earning.toStringAsFixed(0)}',
              style:
                  TextStyle(color: cs.appAccent, fontWeight: FontWeight.bold)),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right, color: cs.textSecondary, size: 16),
        ]),
      ),
    );
  }
}

class _TripDetail extends StatelessWidget {
  final RideModel ride;
  const _TripDetail({required this.ride});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pickup = ride.pickupLocation.split('|')[0];
    final dest = ride.destination.split('|')[0];
    final earning = ride.fare * (1 - AppConstants.commissionPercent);
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: cs.border, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        const Text('Trip Details',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        _Row('From', pickup),
        _Row('To', dest),
        _Row('Fare', '₦${ride.fare.toStringAsFixed(0)}'),
        _Row('Your Earnings', '₦${earning.toStringAsFixed(0)}'),
        _Row('Vehicle', ride.rideType.name.toUpperCase()),
        _Row('Date',
            '${ride.createdAt.day}/${ride.createdAt.month}/${ride.createdAt.year}'),
        const SizedBox(height: 8),
      ]),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  const _Row(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: TextStyle(color: cs.textSecondary, fontSize: 13)),
        Text(value,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500)),
      ]),
    );
  }
}
