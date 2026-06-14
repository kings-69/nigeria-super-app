import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../screens/auth/driver_login_screen.dart';
import '../screens/auth/driver_register_screen.dart'
    deferred as register_screen;
import '../screens/auth/driver_set_password_screen.dart'
    deferred as set_password_screen;
import '../screens/auth/driver_collect_name_screen.dart'
    deferred as collect_details_screen;
import '../screens/auth/document_upload_screen.dart'
    deferred as document_upload_screen;
import '../screens/auth/pending_approval_screen.dart'
    deferred as pending_screen;
import '../screens/home/driver_home_screen.dart' deferred as home_screen;
import '../screens/settings_screen.dart' deferred as settings_screen;
import '../screens/wallet/wallet_screen.dart' deferred as wallet_screen;
import '../screens/wallet/bank_account_screen.dart' deferred as bank_screen;
import '../widgets/deferred_screen.dart';
import '../widgets/skeletons.dart';

bool get _isFirebaseSupported =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

bool _hasRequiredDocuments(Map<String, dynamic> data) {
  final docs = data['documents'] as Map<String, dynamic>? ?? {};
  final idPhotoUrl = docs['id_photo_base64'] as String? ??
      docs['id_photo_url'] as String? ??
      docs['gov_id_url'] as String? ??
      '';
  final vehiclePhotoUrl = docs['vehicle_photo_base64'] as String? ??
      docs['vehicle_photo_url'] as String? ??
      '';
  final licensePhotoUrl = docs['license_photo_base64'] as String? ??
      docs['license_url'] as String? ??
      docs['license_photo_url'] as String? ??
      '';
  final nin = docs['nin'] as String? ?? data['nin'] as String? ?? '';
  final plate =
      docs['plate_number'] as String? ?? data['vehicle_plate'] as String? ?? '';
  final vehicleType =
      docs['vehicle_type'] as String? ?? data['vehicle_type'] as String? ?? '';
  return idPhotoUrl.isNotEmpty &&
      vehiclePhotoUrl.isNotEmpty &&
      licensePhotoUrl.isNotEmpty &&
      nin.trim().isNotEmpty &&
      plate.trim().isNotEmpty &&
      vehicleType.trim().isNotEmpty;
}

final driverRouter = GoRouter(
  initialLocation: '/login',
  redirect: (context, state) async {
    final loc = state.matchedLocation;
    final isAuthRoute = loc == '/login' ||
        loc == '/register' ||
        loc == '/set-password' ||
        loc == '/collect-name' ||
        loc == '/collect-details';
    final isSetupRoute = loc == '/upload-docs' || loc == '/pending';

    if (!_isFirebaseSupported) return loc == '/login' ? null : '/login';

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return isAuthRoute ? null : '/login';

    final doc = await FirebaseFirestore.instance
        .collection('drivers')
        .doc(user.uid)
        .get();
    if (!doc.exists) {
      return (loc == '/register' ||
              loc == '/collect-name' ||
              loc == '/collect-details')
          ? null
          : '/register';
    }

    final data = doc.data() ?? <String, dynamic>{};
    if (data['role'] != 'driver') {
      await FirebaseAuth.instance.signOut();
      return '/login';
    }
    final verificationStatus =
        data['verification_status'] as String? ?? 'pending';
    final accountStatus = data['account_status'] as String? ?? 'pending';
    final hasDocuments = _hasRequiredDocuments(data);

    if (!hasDocuments) return loc == '/upload-docs' ? null : '/upload-docs';

    if (verificationStatus != 'approved' || accountStatus != 'active') {
      return loc == '/pending' ? null : '/pending';
    }

    if (isAuthRoute || isSetupRoute) return '/home';
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (_, __) => const DriverLoginScreen()),
    GoRoute(
      path: '/register',
      builder: (_, __) => DeferredScreen(
        loadLibrary: register_screen.loadLibrary,
        placeholder: const Scaffold(body: DriverSettingsScreenSkeleton()),
        builder: (_) => register_screen.DriverRegisterScreen(),
      ),
    ),
    GoRoute(
      path: '/set-password',
      builder: (_, state) => DeferredScreen(
        loadLibrary: set_password_screen.loadLibrary,
        placeholder: const Scaffold(body: DriverSettingsScreenSkeleton()),
        builder: (_) => set_password_screen.DriverSetPasswordScreen(
          phoneNumber: state.extra as String? ?? '',
        ),
      ),
    ),
    GoRoute(
      path: '/collect-details',
      builder: (_, state) => DeferredScreen(
        loadLibrary: collect_details_screen.loadLibrary,
        placeholder: const Scaffold(body: DriverSettingsScreenSkeleton()),
        builder: (_) => collect_details_screen.DriverCollectDetailsScreen(
          args: state.extra as dynamic,
        ),
      ),
    ),
    GoRoute(
      path: '/collect-name',
      builder: (_, state) => DeferredScreen(
        loadLibrary: collect_details_screen.loadLibrary,
        placeholder: const Scaffold(body: DriverSettingsScreenSkeleton()),
        builder: (_) => collect_details_screen.DriverCollectDetailsScreen(
          args: state.extra as dynamic,
        ),
      ),
    ),
    GoRoute(
      path: '/upload-docs',
      builder: (_, __) => DeferredScreen(
        loadLibrary: document_upload_screen.loadLibrary,
        placeholder: const Scaffold(body: DriverSettingsScreenSkeleton()),
        builder: (_) => document_upload_screen.DocumentUploadScreen(),
      ),
    ),
    GoRoute(
      path: '/pending',
      builder: (_, __) => DeferredScreen(
        loadLibrary: pending_screen.loadLibrary,
        placeholder: const Scaffold(body: DriverSettingsScreenSkeleton()),
        builder: (_) => pending_screen.PendingApprovalScreen(),
      ),
    ),
    GoRoute(
      path: '/home',
      builder: (_, __) => DeferredScreen(
        loadLibrary: home_screen.loadLibrary,
        placeholder: const Scaffold(body: DriverHomeScreenSkeleton()),
        builder: (_) => home_screen.DriverHomeScreen(),
      ),
    ),
    GoRoute(
      path: '/settings',
      builder: (_, __) => DeferredScreen(
        loadLibrary: settings_screen.loadLibrary,
        placeholder: const Scaffold(body: DriverSettingsScreenSkeleton()),
        builder: (_) => settings_screen.SettingsScreen(showBackButton: true),
      ),
    ),
    GoRoute(
      path: '/wallet',
      builder: (_, __) => DeferredScreen(
        loadLibrary: wallet_screen.loadLibrary,
        placeholder: const Scaffold(body: EarningsScreenSkeleton()),
        builder: (_) => wallet_screen.WalletScreen(),
      ),
    ),
    GoRoute(
      path: '/bank-account',
      builder: (_, __) => DeferredScreen(
        loadLibrary: bank_screen.loadLibrary,
        placeholder: const Scaffold(body: DriverSettingsScreenSkeleton()),
        builder: (_) => bank_screen.BankAccountScreen(),
      ),
    ),
  ],
);
