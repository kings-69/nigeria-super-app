import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';

class TermsScreen extends StatelessWidget {
  const TermsScreen({super.key});
  static const sections = [
    (
      'Driver Agreement',
      'By driving with RideApp, you agree to follow all platform rules, local transport regulations, and safety standards for every trip.'
    ),
    (
      'Commission',
      'RideApp retains a 15% service fee from each completed trip. Your net earnings are shown after commission in the earnings screen.'
    ),
    (
      'Documents',
      'Drivers must provide valid identification, license, vehicle photos, NIN, and plate number before approval. Expired or false documents may lead to suspension.'
    ),
    (
      'Vehicle Standards',
      'Your vehicle must be roadworthy, clean, insured, and match the approved vehicle details on your account.'
    ),
    (
      'Trip Conduct',
      'Accept trips only when ready to complete them. Repeated cancellations, unsafe conduct, or fare disputes may result in account review.'
    ),
    (
      'Support',
      'For driver support, contact support@rideapp.ng or +234 800 RIDEAPP.'
    ),
  ];
  @override
  Widget build(BuildContext context) =>
      const _LegalLayout(title: 'Terms of Use', sections: sections);
}

class _LegalLayout extends StatelessWidget {
  final String title;
  final List<(String, String)> sections;
  const _LegalLayout({required this.title, required this.sections});
  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    return Scaffold(
        body: SafeArea(
            child: Column(children: [
      _Header(title: title),
      Expanded(
          child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                  children: sections
                      .map((s) => GlassCard(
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
                              ])))
                      .toList()))),
    ])));
  }
}

class _Header extends StatelessWidget {
  final String title;
  const _Header({required this.title});
  @override
  Widget build(BuildContext context) => SizedBox(
      height: 56,
      child: Row(children: [
        IconButton(
            onPressed: () => Navigator.pop(context),
            icon: Icon(Icons.arrow_back_ios_new,
                size: 20, color: Theme.of(context).colorScheme.onSurface)),
        Expanded(
            child: Text(title,
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                    fontSize: 20, fontWeight: FontWeight.w800))),
        const SizedBox(width: 48),
      ]));
}
