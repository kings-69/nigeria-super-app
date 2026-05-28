import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../shared/app_colors.dart';

/// Checks Firestore role and routes to correct home screen
class RoleHomeScreen extends StatefulWidget {
  const RoleHomeScreen({super.key});
  @override
  State<RoleHomeScreen> createState() => _RoleHomeScreenState();
}

class _RoleHomeScreenState extends State<RoleHomeScreen> {
  @override
  void initState() {
    super.initState();
    _route();
  }

  Future<void> _route() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) context.go('/category');
      return;
    }
    try {
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (!mounted) return;
      if (!doc.exists) {
        context.go('/profile-setup?role=customer');
        return;
      }
      final data = doc.data()!;
      final status = data['accountStatus'] as String? ?? 'active';
      if (status == 'banned') {
        context.go(
            '/banned?reason=${Uri.encodeComponent(data['banReason'] ?? 'Violation of terms')}');
        return;
      }
      final role = data['role'] as String? ?? 'customer';
      if (role == 'driver') {
        final driverDoc = await FirebaseFirestore.instance
            .collection('drivers')
            .doc(uid)
            .get();
        if (!mounted) return;
        final driverStatus =
            driverDoc.data()?['status'] as String? ?? 'pending';
        if (driverStatus == 'pending') {
          context.go('/pending-approval');
          return;
        }
        if (driverStatus == 'rejected') {
          context.go('/banned?reason=Driver application rejected');
          return;
        }
        context.go('/driver-home');
      } else {
        context.go('/customer-home');
      }
    } catch (_) {
      if (mounted) context.go('/customer-home');
    }
  }

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: AppColors.background,
        body:
            Center(child: CircularProgressIndicator(color: AppColors.primary)),
      );
}
