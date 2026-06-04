import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

class RedirectScreen extends StatelessWidget {
  final String role;
  const RedirectScreen({super.key, required this.role});
  @override
  Widget build(BuildContext context) => Scaffold(
          body: Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
        CircularProgressIndicator(
            color: role == 'driver' ? AppTheme.green : AppTheme.amber),
        const SizedBox(height: 16),
        Text('Redirecting...',
            style: GoogleFonts.plusJakartaSans(
                fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text(
            'Open the RideApp ${role == 'driver' ? 'Driver' : 'Customer'} app to continue.',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(color: Colors.white54)),
      ])));
}
