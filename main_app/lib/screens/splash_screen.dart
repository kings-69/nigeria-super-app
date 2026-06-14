import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/skeletons.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<double> _scale;
  bool _showSkeleton = true;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800));
    final curve =
        CurvedAnimation(parent: _controller, curve: Curves.easeOutBack);
    _opacity = Tween<double>(begin: 0, end: 1)
        .animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
    _scale = Tween<double>(begin: 0.6, end: 1).animate(curve);
    _controller.forward();
    Future.delayed(const Duration(milliseconds: 150), () {
      if (mounted) setState(() => _showSkeleton = false);
    });
    Future.delayed(const Duration(milliseconds: 2500), _routeNext);
  }

  Future<void> _routeNext() async {
    if (!mounted) return;
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      Navigator.pushReplacementNamed(context, '/onboarding');
      return;
    }
    final uid = user.uid;
    final userDoc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    if (!mounted) return;
    if (userDoc.data()?['role'] == 'customer') {
      Navigator.pushReplacementNamed(context, '/customer');
      return;
    }
    final driverDoc =
        await FirebaseFirestore.instance.collection('drivers').doc(uid).get();
    if (!mounted) return;
    if (driverDoc.data()?['role'] == 'driver') {
      Navigator.pushReplacementNamed(context, '/driver');
    } else {
      Navigator.pushReplacementNamed(context, '/role');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _showSkeleton
      ? const SplashSkeleton()
      : Scaffold(
          backgroundColor: Colors.black,
          body: Center(
            child: FadeTransition(
              opacity: _opacity,
              child: ScaleTransition(
                scale: _scale,
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                          color: AppTheme.amber,
                          borderRadius: BorderRadius.circular(20)),
                      child: const Icon(Icons.directions_car_rounded,
                          color: Colors.white, size: 40)),
                  const SizedBox(height: 16),
                  Text('RideApp',
                      style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 4),
                  Text("Abuja's Ride Platform",
                      style: GoogleFonts.plusJakartaSans(
                          color: Colors.white.withValues(alpha: 0.55),
                          fontSize: 14)),
                ]),
              ),
            ),
          ),
        );
}
