import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared/shared.dart' hide AppTheme;
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import 'active_trip_screen.dart';

class TripRequestSheet extends StatefulWidget {
  final RideModel ride;
  final String passengerName;
  final double passengerRating;
  final String paymentMethod;

  const TripRequestSheet(
      {super.key,
      required this.ride,
      required this.passengerName,
      required this.passengerRating,
      required this.paymentMethod});

  static Future<void> show(BuildContext context, RideModel ride) {
    return showModalBottomSheet(
      context: context,
      isDismissible: false,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TripRequestSheet(
          ride: ride,
          passengerName: 'Passenger',
          passengerRating: 4.7,
          paymentMethod: 'cash'),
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
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _seconds--);
      if (_seconds <= 0) {
        timer.cancel();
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
                passengerPhone: '+2348012345678')));
  }

  void _decline() {
    _timer?.cancel();
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    final pickup = widget.ride.pickupLocation.split('|')[0];
    final dest = widget.ride.destination.split('|')[0];
    final isCash = widget.paymentMethod == 'cash';
    final countdownColor = _seconds < 5
        ? AppTheme.danger
        : _seconds < 10
            ? AppTheme.amber
            : glass.textSecondary;

    return GlassCard(
      borderRadius: 28,
      padding: const EdgeInsets.all(24),
      child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
                child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                        color: glass.glassBorder,
                        borderRadius: BorderRadius.circular(2)))),
            const SizedBox(height: 16),
            Row(children: [
              Expanded(
                  child: Text('New Ride Request',
                      style: GoogleFonts.plusJakartaSans(
                          color: text,
                          fontSize: 18,
                          fontWeight: FontWeight.w800))),
              Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                      color: countdownColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(50),
                      border: Border.all(
                          color: countdownColor.withValues(alpha: 0.35))),
                  child: Text('${_seconds}s',
                      style: GoogleFonts.plusJakartaSans(
                          color: countdownColor, fontWeight: FontWeight.w800))),
            ]),
            const SizedBox(height: 16),
            GlassCard(
                borderRadius: 16,
                padding: const EdgeInsets.all(16),
                child: Column(children: [
                  _LocationRow(color: AppTheme.green, text: pickup),
                  Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Align(
                          alignment: Alignment.centerLeft,
                          child: Container(
                              width: 1, height: 18, color: glass.glassBorder))),
                  _LocationRow(color: glass.textSecondary, text: dest),
                ])),
            const SizedBox(height: 12),
            Row(children: [
              GlassCard(
                  borderRadius: 50,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  borderColor: AppTheme.green,
                  child: Text('₦${widget.ride.fare.toStringAsFixed(0)}',
                      style: GoogleFonts.plusJakartaSans(
                          color: AppTheme.green,
                          fontSize: 18,
                          fontWeight: FontWeight.w800))),
              const SizedBox(width: 8),
              Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                      color: (isCash ? AppTheme.amber : Colors.blue)
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(50)),
                  child: Text(isCash ? 'CASH' : 'CARD',
                      style: GoogleFonts.plusJakartaSans(
                          color: isCash ? AppTheme.amber : Colors.blue,
                          fontSize: 12,
                          fontWeight: FontWeight.w800))),
              const SizedBox(width: 8),
              GlassCard(
                  borderRadius: 50,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Text('~5 km',
                      style: GoogleFonts.plusJakartaSans(
                          color: glass.textSecondary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700))),
            ]),
            const SizedBox(height: 20),
            Row(children: [
              Expanded(
                  child: OutlinedButton(
                      onPressed: _decline,
                      style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.danger,
                          side: const BorderSide(color: AppTheme.danger),
                          minimumSize: const Size.fromHeight(54),
                          shape: const StadiumBorder()),
                      child: Text('Decline',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 15, fontWeight: FontWeight.w800)))),
              const SizedBox(width: 12),
              Expanded(
                  child: ElevatedButton(
                      onPressed: _accept,
                      style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.green,
                          foregroundColor: Colors.black,
                          minimumSize: const Size.fromHeight(54),
                          shape: const StadiumBorder()),
                      child: Text('Accept',
                          style: GoogleFonts.plusJakartaSans(
                              fontSize: 15, fontWeight: FontWeight.w800)))),
            ]),
          ]),
    );
  }
}

class _LocationRow extends StatelessWidget {
  final Color color;
  final String text;
  const _LocationRow({required this.color, required this.text});
  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 10),
        Expanded(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 14, fontWeight: FontWeight.w800))),
      ]);
}
