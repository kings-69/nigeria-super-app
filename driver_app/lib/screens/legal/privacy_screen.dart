import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';

class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});
  static const sections = [
    (
      'Information We Collect',
      'We collect your account details, driver documents, vehicle information, location data during online sessions and trips, and payment details for withdrawals.'
    ),
    (
      'How We Use Information',
      'We use your information to verify your account, match trips, calculate earnings, process withdrawals, improve safety, and prevent fraud.'
    ),
    (
      'Location Data',
      'Driver location is collected while you are online or on an active trip so customers can see pickup progress and requests can be routed accurately.'
    ),
    (
      'Payment Security',
      'Bank and payout information is stored securely and only used for driver withdrawals and required compliance checks.'
    ),
    (
      'Your Rights',
      'You may request access, correction, or deletion of personal data by contacting privacy@rideapp.ng.'
    ),
    ('Contact', 'Privacy concerns: privacy@rideapp.ng | +234 800 RIDEAPP'),
  ];
  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    return Scaffold(
        body: SafeArea(
            child: Column(children: [
      SizedBox(
          height: 56,
          child: Row(children: [
            IconButton(
                onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.arrow_back_ios_new,
                    size: 20, color: Theme.of(context).colorScheme.onSurface)),
            Expanded(
                child: Text('Privacy Policy',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                        fontSize: 20, fontWeight: FontWeight.w800))),
            const SizedBox(width: 48),
          ])),
      Expanded(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Last updated: June 2026',
                        style: GoogleFonts.plusJakartaSans(
                            color: glass.textSecondary, fontSize: 13)),
                    const SizedBox(height: 14),
                    ...sections.map((s) => GlassCard(
                        margin: const EdgeInsets.only(bottom: 12),
                        borderRadius: 16,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(s.$1,
                                  style: GoogleFonts.plusJakartaSans(
                                      color: AppTheme.green,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w800)),
                              const SizedBox(height: 8),
                              Text(s.$2,
                                  style: GoogleFonts.plusJakartaSans(
                                      color: glass.textSecondary,
                                      fontSize: 13,
                                      height: 1.6)),
                            ]))),
                  ]))),
    ])));
  }
}
