import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../screens/splash_screen.dart';
import '../screens/auth/login_screen.dart' deferred as login_screen;
import '../screens/auth/register_screen.dart' deferred as register_screen;
import '../screens/auth/collect_name_screen.dart'
    deferred as collect_name_screen;
import '../screens/home/home_screen.dart' deferred as home_screen;
import '../screens/profile/personal_info_screen.dart';
import '../widgets/deferred_screen.dart';
import '../widgets/skeletons.dart';

bool get _isFirebaseSupported =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

final appRouter = GoRouter(
  initialLocation: '/',
  redirect: (context, state) async {
    final user =
        _isFirebaseSupported ? FirebaseAuth.instance.currentUser : null;
    final isLoggedIn = user != null;

    final loc = state.matchedLocation;
    final isAuthRoute = loc == '/' ||
        loc == '/login' ||
        loc == '/register' ||
        loc == '/collect-name' ||
        loc == '/collect-details';

    if (!isLoggedIn && !isAuthRoute) return '/login';
    if (isLoggedIn && !isAuthRoute) {
      final profile = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (!profile.exists || profile.data()?['role'] != 'customer') {
        await FirebaseAuth.instance.signOut();
        return '/login';
      }
    }
    if (isLoggedIn && loc == '/') return '/home';
    if (isLoggedIn && (loc == '/login' || loc == '/register')) return '/home';

    return null;
  },
  routes: [
    GoRoute(path: '/', builder: (ctx, state) => const SplashScreen()),
    GoRoute(
      path: '/login',
      builder: (ctx, state) => DeferredScreen(
        loadLibrary: login_screen.loadLibrary,
        placeholder: const Scaffold(body: HomeScreenSkeleton()),
        builder: (_) => login_screen.LoginScreen(),
      ),
    ),
    GoRoute(
      path: '/register',
      builder: (ctx, state) => DeferredScreen(
        loadLibrary: register_screen.loadLibrary,
        placeholder: const Scaffold(body: HomeScreenSkeleton()),
        builder: (_) => register_screen.RegisterScreen(),
      ),
    ),
    GoRoute(
      path: '/collect-details',
      builder: (ctx, state) => DeferredScreen(
        loadLibrary: collect_name_screen.loadLibrary,
        placeholder: const Scaffold(body: HomeScreenSkeleton()),
        builder: (_) => collect_name_screen.CollectDetailsScreen(
          args: state.extra as dynamic,
        ),
      ),
    ),
    GoRoute(
      path: '/collect-name',
      builder: (ctx, state) => DeferredScreen(
        loadLibrary: collect_name_screen.loadLibrary,
        placeholder: const Scaffold(body: HomeScreenSkeleton()),
        builder: (_) => collect_name_screen.CollectDetailsScreen(
          args: state.extra as dynamic,
        ),
      ),
    ),
    GoRoute(
      path: '/home',
      builder: (ctx, state) => DeferredScreen(
        loadLibrary: home_screen.loadLibrary,
        placeholder: const Scaffold(body: HomeScreenSkeleton()),
        builder: (_) => home_screen.HomeScreen(),
      ),
    ),
    GoRoute(
      path: '/personal-info',
      builder: (ctx, state) => const PersonalInfoScreen(),
    ),
  ],
);
