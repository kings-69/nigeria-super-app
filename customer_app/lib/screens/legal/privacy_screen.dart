import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static const _sections = [
    (
      'Information We Collect',
      'We collect information you provide (name, email, phone), location data during trips, payment information (processed securely via Paystack), and device information for security purposes.'
    ),
    (
      'How We Use Your Information',
      'Your information is used to provide ride services, process payments, improve our platform, send service updates, and ensure safety. We do not use your data for advertising without consent.'
    ),
    (
      'Location Data',
      'Location access is required to match you with nearby drivers and calculate fares. Location data is only actively collected during trips and is not stored after trip completion.'
    ),
    (
      'Data Security',
      'We use industry-standard encryption to protect your data. Payment data is processed by Paystack and never stored on our servers. Your account is protected by Firebase Authentication.'
    ),
    (
      'Your Rights',
      'You may request access to, correction of, or deletion of your personal data at any time by contacting support@rideapp.ng. Account deletion removes all personal data within 30 days.'
    ),
    (
      'Contact',
      'Privacy concerns: privacy@rideapp.ng | Data Protection Officer: +234 800 RIDEAPP'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    final amber = Theme.of(context).colorScheme.primary;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 56,
              child: Row(
                children: [
                  IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: Icon(Icons.arrow_back_ios_new,
                          size: 20, color: text)),
                  Expanded(
                      child: Text('Privacy Policy',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.plusJakartaSans(
                              color: text,
                              fontSize: 20,
                              fontWeight: FontWeight.w800))),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Last updated: June 2026',
                        style: GoogleFonts.plusJakartaSans(
                            color: glass.textSecondary, fontSize: 13)),
                    const SizedBox(height: 14),
                    ..._sections.map((section) => GlassCard(
                          margin: const EdgeInsets.only(bottom: 12),
                          borderRadius: 16,
                          padding: const EdgeInsets.all(16),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(section.$1,
                                    style: GoogleFonts.plusJakartaSans(
                                        color: amber,
                                        fontSize: 15,
                                        fontWeight: FontWeight.w800)),
                                const SizedBox(height: 8),
                                Text(section.$2,
                                    style: GoogleFonts.plusJakartaSans(
                                        color: glass.textSecondary,
                                        fontSize: 13,
                                        height: 1.6)),
                              ]),
                        )),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
