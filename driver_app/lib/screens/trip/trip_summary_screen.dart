import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared/shared.dart';

class TripSummaryScreen extends StatefulWidget {
  final RideModel ride;
  final String passengerName;
  final Duration duration;

  const TripSummaryScreen({
    super.key,
    required this.ride,
    required this.passengerName,
    required this.duration,
  });

  @override
  State<TripSummaryScreen> createState() => _TripSummaryScreenState();
}

class _TripSummaryScreenState extends State<TripSummaryScreen> {
  @override
  void initState() {
    super.initState();
    _saveTrip();
  }

  Future<void> _saveTrip() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final db = FirebaseFirestore.instance;
      final batch = db.batch();
      final now = DateTime.now().toIso8601String();
      final fare = widget.ride.fare;
      final payout = fare * (1 - AppConstants.commissionPercent);

      final tripRef =
          db.collection('drivers').doc(uid).collection('trips').doc();
      batch.set(tripRef, {
        'ride_id': widget.ride.id,
        'passenger_name': widget.passengerName,
        'pickup': widget.ride.pickupLocation.split('|')[0],
        'destination': widget.ride.destination.split('|')[0],
        'fare': fare,
        'driver_payout': payout,
        'platform_fee': fare * AppConstants.commissionPercent,
        'duration_seconds': widget.duration.inSeconds,
        'ride_type': widget.ride.rideType.name,
        'completed_at': now,
      });

      batch.update(
          db.collection('rides').doc(widget.ride.id), {'status': 'completed'});

      await batch.commit();

      // Fire-and-forget — permission failures are silent
      db.collection('app_stats').doc('totals').set({
        'totalRevenue': FieldValue.increment(fare),
      }, SetOptions(merge: true)).catchError((_) {});
      db.collection('drivers').doc(uid).update({
        'total_trips': FieldValue.increment(1),
      }).catchError((_) {});
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Could not save trip. Please try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final fare = widget.ride.fare;
    final payout = fare * (1 - AppConstants.commissionPercent);
    final fee = fare * AppConstants.commissionPercent;
    final mins = widget.duration.inMinutes;
    final pickup = widget.ride.pickupLocation.split('|')[0];
    final dest = widget.ride.destination.split('|')[0];

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: cs.appAccent.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child:
                        Icon(Icons.check_circle, color: cs.appAccent, size: 44),
                  ),
                  const SizedBox(height: 16),
                  const Text('Trip Complete!',
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(widget.passengerName,
                      style: TextStyle(color: cs.textSecondary, fontSize: 14)),
                  const SizedBox(height: 24),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: cs.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cs.border, width: 0.5),
                    ),
                    child: Column(children: [
                      _SummaryRow(label: 'Duration', value: '$mins min'),
                      _SummaryRow(
                          label: 'Vehicle',
                          value: widget.ride.rideType.name.toUpperCase()),
                      _SummaryRow(label: 'Payment', value: 'Cash'),
                      Divider(color: cs.border, height: 24),
                      _SummaryRow(
                          label: 'Total Fare',
                          value: '₦${fare.toStringAsFixed(0)}'),
                      _SummaryRow(
                        label:
                            'Platform Fee (${(AppConstants.commissionPercent * 100).toStringAsFixed(0)}%)',
                        value: '- ₦${fee.toStringAsFixed(0)}',
                        valueColor: cs.appRed,
                      ),
                      Divider(color: cs.border, height: 24),
                      _SummaryRow(
                        label: 'Your Earnings',
                        value: '₦${payout.toStringAsFixed(0)}',
                        valueColor: cs.appAccent,
                        bold: true,
                      ),
                    ]),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cs.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cs.border, width: 0.5),
                    ),
                    child: Column(children: [
                      Row(children: [
                        Icon(Icons.circle, color: cs.primary, size: 10),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(pickup,
                                style: const TextStyle(fontSize: 13),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis)),
                      ]),
                      const SizedBox(height: 6),
                      Row(children: [
                        Icon(Icons.square_rounded,
                            color: cs.appAccent, size: 10),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(dest,
                                style: const TextStyle(fontSize: 13),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis)),
                      ]),
                    ]),
                  ),
                  const SizedBox(height: 32),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () =>
                          Navigator.popUntil(context, (r) => r.isFirst),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      child: const Text('Done',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool bold;
  const _SummaryRow(
      {required this.label,
      required this.value,
      this.valueColor,
      this.bold = false});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: cs.textSecondary, fontSize: 13)),
          Text(value,
              style: TextStyle(
                color: valueColor ?? cs.onSurface,
                fontSize: bold ? 16 : 13,
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              )),
        ],
      ),
    );
  }
}
