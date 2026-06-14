import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../widgets/app_back_button.dart';
import 'package:shared/shared.dart';
import '../../services/driver_auth_service.dart';
import '../../utils/responsive.dart';

class PendingApprovalScreen extends StatefulWidget {
  const PendingApprovalScreen({super.key});
  @override
  State<PendingApprovalScreen> createState() => _PendingApprovalScreenState();
}

class _PendingApprovalScreenState extends State<PendingApprovalScreen> {
  final _auth = DriverAuthService();
  StreamSubscription? _sub;

  @override
  void initState() {
    super.initState();
    _listenForApproval();
  }

  void _listenForApproval() {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;

    _sub = _auth.driverProfileStream(uid).listen((driver) {
      if (driver != null && mounted) {
        if (driver.status == DriverStatus.active) {
          context.go('/home');
        } else if (driver.status == DriverStatus.banned) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content:
                    Text('Your account has been suspended. Contact support.')),
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: responsiveBody(
        Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: AppBackButton(),
              ),
              const SizedBox(height: 20),
              Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  color: const Color(0xFF6C63FF).withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.hourglass_top_rounded,
                    color: Color(0xFF6C63FF), size: 48),
              ),
              const SizedBox(height: 28),
              const Text('Under Review',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              const Text(
                'Your documents have been submitted. Our team will review and approve your account within 24 hours.',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: Color(0xFF888888), fontSize: 14, height: 1.6),
              ),
              const SizedBox(height: 40),
              _StatusStep(
                  icon: Icons.check_circle,
                  label: 'Documents submitted',
                  done: true),
              const SizedBox(height: 12),
              _StatusStep(
                  icon: Icons.manage_search,
                  label: 'Admin review in progress',
                  done: false),
              const SizedBox(height: 12),
              _StatusStep(
                  icon: Icons.verified,
                  label: 'Account activated',
                  done: false),
              const SizedBox(height: 48),
              const Text('This page will update automatically when approved.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF555555), fontSize: 12)),
              const SizedBox(height: 16),
              TextButton(
                onPressed: () async {
                  final router = GoRouter.of(context);
                  await _auth.signOut();
                  router.go('/login');
                },
                child: const Text('Sign out',
                    style: TextStyle(color: Color(0xFF888888))),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusStep extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool done;
  const _StatusStep(
      {required this.icon, required this.label, required this.done});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon,
            color: done ? const Color(0xFF3ECF8E) : const Color(0xFF333355),
            size: 20),
        const SizedBox(width: 12),
        Text(label,
            style: TextStyle(
              color: done ? Colors.white : const Color(0xFF555555),
              fontSize: 14,
            )),
      ],
    );
  }
}
