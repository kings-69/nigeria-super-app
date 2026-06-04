import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';

class SuccessScreen extends StatefulWidget {
  final String role;
  final String name;
  const SuccessScreen({super.key, required this.role, required this.name});
  @override
  State<SuccessScreen> createState() => _SuccessScreenState();
}

class _SuccessScreenState extends State<SuccessScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 650))
      ..forward();
    _scale = CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDriver = widget.role == 'driver';
    final accent = isDriver ? AppTheme.green : AppTheme.amber;
    return Scaffold(
        body: Center(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  ScaleTransition(
                      scale: _scale,
                      child: Container(
                          width: 80,
                          height: 80,
                          decoration: const BoxDecoration(
                              color: AppTheme.green, shape: BoxShape.circle),
                          child: const Icon(Icons.check_rounded,
                              color: Colors.white, size: 40))),
                  const SizedBox(height: 24),
                  Text("You're all set!",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text('Welcome to RideApp, ${widget.name}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 16)),
                  const SizedBox(height: 32),
                  GlassCard(
                      borderRadius: 20,
                      padding: const EdgeInsets.all(20),
                      child: Row(children: [
                        Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                                color: accent,
                                borderRadius: BorderRadius.circular(14)),
                            child: Icon(
                                isDriver
                                    ? Icons.drive_eta_rounded
                                    : Icons.person_rounded,
                                color: Colors.white)),
                        const SizedBox(width: 14),
                        Expanded(
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                              Text(
                                  'You joined as a ${isDriver ? 'Driver' : 'Customer'}',
                                  style: GoogleFonts.plusJakartaSans(
                                      color: Colors.white,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 6),
                              Text(
                                  isDriver
                                      ? 'Open the RideApp Driver app to complete verification and start earning'
                                      : 'Open the RideApp Customer app to book your first ride',
                                  style: GoogleFonts.plusJakartaSans(
                                      color:
                                          Colors.white.withValues(alpha: 0.55),
                                      fontSize: 13,
                                      height: 1.35)),
                            ])),
                      ])),
                  const SizedBox(height: 32),
                  SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                          onPressed: () => Navigator.pushNamedAndRemoveUntil(
                              context, '/', (_) => false),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: Colors.black,
                              shape: const StadiumBorder()),
                          child: Text('Got it!',
                              style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16, fontWeight: FontWeight.w800)))),
                ]))));
  }
}
