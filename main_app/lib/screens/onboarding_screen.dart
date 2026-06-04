import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _index = 0;
  static const _slides = [
    (
      Icons.directions_car_rounded,
      AppTheme.amber,
      'Ride anywhere\nin Abuja',
      'Fast pickups, upfront fares, safe and reliable drivers at your fingertips.'
    ),
    (
      Icons.account_balance_wallet_rounded,
      AppTheme.green,
      'Earn on your\nschedule',
      'Drive when you want, earn what you deserve. Join hundreds of drivers making money daily.'
    ),
    (
      Icons.verified_user_rounded,
      AppTheme.purple,
      'Safe, fast,\nreliable',
      'Every trip is tracked, every driver is verified. Your safety is our top priority.'
    ),
  ];
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _finish() => Navigator.pushReplacementNamed(context, '/role');
  @override
  Widget build(BuildContext context) => Scaffold(
          body: Stack(children: [
        PageView.builder(
            controller: _controller,
            itemCount: _slides.length,
            onPageChanged: (v) => setState(() => _index = v),
            itemBuilder: (_, i) => _Slide(data: _slides[i], index: i)),
        SafeArea(
            child: Align(
                alignment: Alignment.topRight,
                child: Padding(
                    padding: const EdgeInsets.only(right: 16, top: 8),
                    child: TextButton(
                        onPressed: _finish,
                        child: Text('Skip →',
                            style: GoogleFonts.plusJakartaSans(
                                color: AppTheme.amber,
                                fontSize: 14,
                                fontWeight: FontWeight.w700)))))),
        Align(
            alignment: Alignment.bottomCenter,
            child: SafeArea(
                child: Padding(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(
                              3,
                              (i) => AnimatedContainer(
                                  duration: const Duration(milliseconds: 240),
                                  margin:
                                      const EdgeInsets.symmetric(horizontal: 4),
                                  width: i == _index ? 24 : 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                      color: i == _index
                                          ? AppTheme.amber
                                          : Colors.white.withValues(alpha: 0.3),
                                      borderRadius:
                                          BorderRadius.circular(50))))),
                      const SizedBox(height: 22),
                      SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                              onPressed: () {
                                if (_index == 2) {
                                  _finish();
                                } else {
                                  _controller.nextPage(
                                      duration:
                                          const Duration(milliseconds: 320),
                                      curve: Curves.easeOut);
                                }
                              },
                              style: ElevatedButton.styleFrom(
                                  backgroundColor: _index == 2
                                      ? AppTheme.amber
                                      : Colors.white,
                                  foregroundColor: Colors.black,
                                  shape: const StadiumBorder()),
                              child: Text(
                                  _index == 2 ? 'Get Started' : 'Next →',
                                  style: GoogleFonts.plusJakartaSans(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800)))),
                    ])))),
      ]));
}

class _Slide extends StatelessWidget {
  final (IconData, Color, String, String) data;
  final int index;
  const _Slide({required this.data, required this.index});
  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned(
            top: index == 1 ? 80 : -70,
            right: index == 1 ? -70 : null,
            left: index == 1 ? null : -70,
            child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 35, sigmaY: 35),
                child: Container(
                    width: 220,
                    height: 220,
                    decoration: BoxDecoration(
                        color: data.$2.withValues(alpha: 0.15),
                        shape: BoxShape.circle)))),
        Center(
            child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(data.$1, size: 100, color: data.$2),
                  const SizedBox(height: 28),
                  Text(data.$3,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontSize: 40,
                          fontWeight: FontWeight.w800,
                          height: 1.2)),
                  const SizedBox(height: 16),
                  Text(data.$4,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 16,
                          height: 1.45)),
                ]))),
      ]);
}
