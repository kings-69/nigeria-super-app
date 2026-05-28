import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared/shared.dart';
import 'active_trip_screen.dart';

class TripRequestSheet extends StatefulWidget {
  final RideModel ride;
  final String passengerName;
  final double passengerRating;
  final String paymentMethod;

  const TripRequestSheet({
    super.key,
    required this.ride,
    required this.passengerName,
    required this.passengerRating,
    required this.paymentMethod,
  });

  static Future<void> show(BuildContext context, RideModel ride) {
    return showModalBottomSheet(
      context: context,
      isDismissible: false,
      backgroundColor: Colors.transparent,
      builder: (_) => TripRequestSheet(
        ride: ride,
        passengerName: 'Passenger',
        passengerRating: 4.7,
        paymentMethod: 'cash',
      ),
    );
  }

  @override
  State<TripRequestSheet> createState() => _TripRequestSheetState();
}

class _TripRequestSheetState extends State<TripRequestSheet> {
  int _seconds = 15;
  Timer? _timer;
  bool _accepting = false;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _seconds--);
      if (_seconds <= 0) {
        t.cancel();
        if (mounted) Navigator.pop(context);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _accept() {
    if (_accepting) return;
    _accepting = true;
    _timer?.cancel();
    Navigator.pop(context);
    Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ActiveTripScreen(
            ride: widget.ride,
            passengerName: widget.passengerName,
            passengerPhone: '+2348012345678',
          ),
        ));
  }

  void _decline() {
    _timer?.cancel();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pickup = widget.ride.pickupLocation.split('|')[0];
    final dest = widget.ride.destination.split('|')[0];
    final isCash = widget.paymentMethod == 'cash';
    final countdownColor = _seconds > 5 ? cs.appAccent : cs.appRed;

    return Container(
      decoration: BoxDecoration(
        color: cs.card,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: cs.border, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('New Trip Request',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Row(children: [
                  const Text('⭐', style: TextStyle(fontSize: 13)),
                  const SizedBox(width: 4),
                  Text('${widget.passengerRating}  •  ${widget.passengerName}',
                      style: TextStyle(color: cs.textSecondary, fontSize: 13)),
                ]),
              ]),
              Stack(alignment: Alignment.center, children: [
                SizedBox(
                  width: 52,
                  height: 52,
                  child: CircularProgressIndicator(
                    value: _seconds / 15,
                    color: countdownColor,
                    backgroundColor: cs.border,
                    strokeWidth: 4,
                  ),
                ),
                Text('$_seconds',
                    style: TextStyle(
                        color: countdownColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 16)),
              ]),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('₦${widget.ride.fare.toStringAsFixed(0)}',
                  style: const TextStyle(
                      fontSize: 28, fontWeight: FontWeight.bold)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: (isCash ? cs.appAccent : cs.primary)
                      .withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: isCash ? cs.appAccent : cs.primary, width: 0.5),
                ),
                child: Text(
                  isCash ? '💵 CASH' : '💳 CARD',
                  style: TextStyle(
                    color: isCash ? cs.appAccent : cs.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _LocationRow(icon: Icons.circle, color: cs.primary, text: pickup),
          Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Container(width: 1, height: 16, color: cs.border)),
          _LocationRow(
              icon: Icons.square_rounded, color: cs.appAccent, text: dest),
          const SizedBox(height: 24),
          Row(children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _decline,
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: cs.appRed),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text('DECLINE',
                    style: TextStyle(
                        color: cs.appRed, fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: _accept,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.accent,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('ACCEPT',
                    style: TextStyle(
                        color: Colors.black, fontWeight: FontWeight.bold)),
              ),
            ),
          ]),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}

class _LocationRow extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;
  const _LocationRow(
      {required this.icon, required this.color, required this.text});

  @override
  Widget build(BuildContext context) => Row(children: [
        Icon(icon, color: color, size: 10),
        const SizedBox(width: 10),
        Expanded(
            child: Text(text,
                style: const TextStyle(fontSize: 14),
                maxLines: 1,
                overflow: TextOverflow.ellipsis)),
      ]);
}
