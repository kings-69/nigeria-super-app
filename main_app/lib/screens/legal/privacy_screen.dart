import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
          body: SafeArea(
              child: Column(children: [
        SizedBox(
            height: 56,
            child: Row(children: [
              IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back_ios_new)),
              Expanded(
                  child: Text('Privacy Policy',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 20, fontWeight: FontWeight.w800))),
              const SizedBox(width: 48)
            ])),
        Expanded(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Last updated: June 2026',
                          style: GoogleFonts.plusJakartaSans(
                              color: Colors.white54)),
                      const SizedBox(height: 14),
                      ...[
                        (
                          'Information We Collect',
                          'We collect account details, phone/email, role information, and authentication data.'
                        ),
                        (
                          'How We Use Data',
                          'We use your data to create the correct customer or driver profile and enable access in the role-specific apps.'
                        ),
                        (
                          'Security',
                          'Authentication is handled through Firebase and shared across RideApp apps.'
                        ),
                        ('Contact', 'Privacy concerns: privacy@rideapp.ng')
                      ].map((s) => GlassCard(
                          margin: const EdgeInsets.only(bottom: 12),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.$1,
                                    style: GoogleFonts.plusJakartaSans(
                                        color: AppTheme.amber,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800)),
                                const SizedBox(height: 8),
                                Text(s.$2,
                                    style: GoogleFonts.plusJakartaSans(
                                        color: Colors.white54, height: 1.6))
                              ])))
                    ])))
      ])));
}
