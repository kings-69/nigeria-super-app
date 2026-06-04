import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});

  static const _sections = [
    (
      '1. Acceptance of Terms',
      'By downloading or using RideApp, you agree to be bound by these Terms of Use. If you do not agree to these terms, please do not use our service. These terms apply to all users including customers and drivers.'
    ),
    (
      '2. Use of Service',
      'RideApp provides a platform connecting passengers with drivers in Nigeria. You must be at least 18 years old to use this service. You agree to provide accurate information and maintain the security of your account.'
    ),
    (
      '3. Payments & Fees',
      'All fares are calculated based on distance and vehicle type. RideApp retains a 15% service fee from each trip. Payments can be made via cash or card. Refunds are processed within 3-5 business days where applicable.'
    ),
    (
      '4. Cancellation Policy',
      'Customers may cancel a trip before a driver accepts without penalty. Cancellations after driver acceptance may incur a cancellation fee of ₦200. Repeated cancellations may result in account suspension.'
    ),
    (
      '5. Privacy & Data',
      'We collect and process your data as described in our Privacy Policy. We do not sell your personal data to third parties. Location data is only collected during active trips.'
    ),
    (
      '6. Contact Us',
      'For questions about these terms, contact us at support@rideapp.ng or call +234 800 RIDEAPP'
    ),
  ];

  @override
  Widget build(BuildContext context) =>
      _LegalLayout(title: 'Terms of Use', sections: _sections);
}

class _LegalLayout extends StatelessWidget {
  final String title;
  final List<(String, String)> sections;

  const _LegalLayout({required this.title, required this.sections});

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
                      child: Text(title,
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
                  children: sections
                      .map((section) => GlassCard(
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
                          ))
                      .toList(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
