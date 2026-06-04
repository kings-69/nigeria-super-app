import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const _Legal(title: 'Terms of Use', sections: [
        (
          'Acceptance of Terms',
          'By using RideApp Nigeria, you agree to our service terms for riders and drivers.'
        ),
        (
          'Platform Use',
          'RideApp connects customers and verified drivers across Abuja and Nigeria.'
        ),
        (
          'Payments',
          'Fares, commissions, and refunds are handled according to the role-specific app policies.'
        ),
        ('Contact', 'For questions, contact support@rideapp.ng.')
      ]);
}

class _Legal extends StatelessWidget {
  final String title;
  final List<(String, String)> sections;
  const _Legal({required this.title, required this.sections});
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
                  child: Text(title,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 20, fontWeight: FontWeight.w800))),
              const SizedBox(width: 48)
            ])),
        Expanded(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                    children: sections
                        .map((s) => GlassCard(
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
                        .toList())))
      ])));
}
