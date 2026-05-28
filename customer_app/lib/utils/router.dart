import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:go_router/go_router.dart';
import '../screens/splash_screen.dart';
import '../screens/auth/login_screen.dart';
import '../screens/auth/register_screen.dart';
import '../screens/auth/set_password_screen.dart';
import '../screens/auth/collect_name_screen.dart';
import '../screens/home/home_screen.dart';

bool get _isFirebaseSupported =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

// DEV BYPASS — set to false before launch
// ⚠️ TODO: REMOVE BEFORE LAUNCH — set to false in production.
const bool kDevBypass = true;

final appRouter = GoRouter(
  initialLocation: '/register',
  redirect: (context, state) {
    final isLoggedIn = _isFirebaseSupported
        ? FirebaseAuth.instance.currentUser != null
        : kDevBypass;

    final loc = state.matchedLocation;
    final isAuthRoute = loc == '/' ||
        loc == '/login' ||
        loc == '/register' ||
        loc == '/set-password' ||
        loc == '/collect-name' ||
        loc == '/collect-details';

    if (!isLoggedIn && !isAuthRoute) return '/login';
    if (isLoggedIn && loc == '/') return '/home';
    if (isLoggedIn && (loc == '/login' || loc == '/register')) return '/home';

    return null;
  },
  routes: [
    GoRoute(path: '/', builder: (ctx, state) => const SplashScreen()),
    GoRoute(path: '/login', builder: (ctx, state) => const LoginScreen()),
    GoRoute(path: '/register', builder: (ctx, state) => const RegisterScreen()),
    GoRoute(
      path: '/set-password',
      builder: (ctx, state) => SetPasswordScreen(
        phoneNumber: state.extra as String? ?? '',
      ),
    ),
    GoRoute(
      path: '/collect-details',
      builder: (ctx, state) => CollectDetailsScreen(
        args: state.extra as CustomerCollectDetailsArgs,
      ),
    ),
    GoRoute(
      path: '/collect-name',
      builder: (ctx, state) => CollectDetailsScreen(
        args: state.extra as CustomerCollectDetailsArgs,
      ),
    ),
    GoRoute(path: '/home', builder: (ctx, state) => const HomeScreen()),
  ],
);
