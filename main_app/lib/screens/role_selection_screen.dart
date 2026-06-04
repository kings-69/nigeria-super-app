import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import 'auth/auth_screen.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({super.key});
  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  String? _role;
  @override
  Widget build(BuildContext context) {
    final accent = _role == 'driver' ? AppTheme.green : AppTheme.amber;
    return Scaffold(
        body: Stack(children: [
      const _Ambient(),
      SafeArea(
          child: Center(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text('I want to...',
                        style: GoogleFonts.plusJakartaSans(
                            color: Colors.white.withValues(alpha: 0.55),
                            fontSize: 16)),
                    const SizedBox(height: 8),
                    Text('Join RideApp',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontSize: 36,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 48),
                    Row(children: [
                      Expanded(
                          child: _RoleCard(
                              role: 'customer',
                              selected: _role == 'customer',
                              color: AppTheme.amber,
                              icon: Icons.person_rounded,
                              title: 'Ride',
                              subtitle: 'Book rides instantly',
                              onTap: () => setState(() => _role = 'customer'))),
                      const SizedBox(width: 14),
                      Expanded(
                          child: _RoleCard(
                              role: 'driver',
                              selected: _role == 'driver',
                              color: AppTheme.green,
                              icon: Icons.drive_eta_rounded,
                              title: 'Drive',
                              subtitle: 'Earn daily income',
                              onTap: () => setState(() => _role = 'driver'))),
                    ]),
                    const SizedBox(height: 32),
                    SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton(
                            onPressed: _role == null
                                ? null
                                : () => Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                        builder: (_) =>
                                            AuthScreen(role: _role!))),
                            style: ElevatedButton.styleFrom(
                                backgroundColor:
                                    _role == null ? Colors.white24 : accent,
                                foregroundColor: Colors.black,
                                shape: const StadiumBorder()),
                            child: Text(
                                _role == null
                                    ? 'Select a role'
                                    : 'Continue as ${_role == 'driver' ? 'Driver' : 'Customer'}',
                                style: GoogleFonts.plusJakartaSans(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800)))),
                  ]))))
    ]));
  }
}

class _RoleCard extends StatelessWidget {
  final String role;
  final bool selected;
  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  const _RoleCard(
      {required this.role,
      required this.selected,
      required this.color,
      required this.icon,
      required this.title,
      required this.subtitle,
      required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
      onTap: onTap,
      child: GlassCard(
          height: 180,
          borderRadius: 24,
          padding: const EdgeInsets.all(20),
          borderColor: selected ? color : null,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                    color: color, borderRadius: BorderRadius.circular(16)),
                child: Icon(icon, color: Colors.white, size: 28)),
            const SizedBox(height: 12),
            Text(title,
                style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(subtitle,
                style: GoogleFonts.plusJakartaSans(
                    color: Colors.white.withValues(alpha: 0.55), fontSize: 12)),
            const Spacer(),
            Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                    color: color, borderRadius: BorderRadius.circular(50)),
                child: Text('Choose →',
                    style: GoogleFonts.plusJakartaSans(
                        color: Colors.black,
                        fontSize: 12,
                        fontWeight: FontWeight.w800))),
          ])));
}

class _Ambient extends StatelessWidget {
  const _Ambient();
  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned(
            top: -90,
            left: -70,
            child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 35, sigmaY: 35),
                child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                        color: AppTheme.amber.withValues(alpha: 0.12),
                        shape: BoxShape.circle)))),
        Positioned(
            bottom: 80,
            right: -70,
            child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 35, sigmaY: 35),
                child: Container(
                    width: 190,
                    height: 190,
                    decoration: BoxDecoration(
                        color: AppTheme.green.withValues(alpha: 0.10),
                        shape: BoxShape.circle)))),
      ]);
}
