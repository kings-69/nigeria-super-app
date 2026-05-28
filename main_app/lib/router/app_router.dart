import 'package:go_router/go_router.dart';
import '../onboarding/splash_screen.dart';
import '../onboarding/landing_screen.dart';
import '../auth/signup_screen.dart';
import '../auth/phone_auth_screen.dart';
import '../auth/profile_setup_screen.dart';
import '../auth/driver_registration_screen.dart';
import '../auth/login_screen.dart';
import '../auth/status_screens.dart';
import '../auth/rating_screens.dart';
import '../customer/customer_shell.dart';
import '../driver/driver_shell.dart';
import '../router/role_home_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(path: '/', builder: (_, __) => const SplashScreen()),
    GoRoute(
        path: '/category', builder: (_, __) => const CategorySelectionScreen()),
    GoRoute(path: '/landing', redirect: (_, __) => '/category'),
    GoRoute(path: '/role-home', builder: (_, __) => const RoleHomeScreen()),
    GoRoute(
      path: '/signup',
      builder: (_, state) => SignupScreen(
        role: state.uri.queryParameters['role'] ?? 'customer',
      ),
    ),
    GoRoute(
      path: '/phone-auth',
      builder: (_, state) => PhoneAuthScreen(
        role: state.uri.queryParameters['role'] ?? 'customer',
        mode: state.uri.queryParameters['mode'] ?? 'signup',
      ),
    ),
    GoRoute(
      path: '/profile-setup',
      builder: (_, state) => ProfileSetupScreen(
        role: state.uri.queryParameters['role'] ?? 'customer',
        name: state.uri.queryParameters['name'],
        email: state.uri.queryParameters['email'],
        phone: state.uri.queryParameters['phone'],
        googleSignin: state.uri.queryParameters['google'] == 'true',
      ),
    ),
    GoRoute(
        path: '/driver-registration',
        builder: (_, __) => const DriverRegistrationScreen()),
    GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
    GoRoute(
        path: '/pending-approval',
        builder: (_, __) => const PendingApprovalScreen()),
    GoRoute(
      path: '/banned',
      builder: (_, state) => BannedScreen(
        reason: state.uri.queryParameters['reason'] ?? 'Account suspended',
      ),
    ),
    GoRoute(path: '/customer-home', builder: (_, __) => const CustomerShell()),
    GoRoute(path: '/driver-home', builder: (_, __) => const DriverShell()),
    GoRoute(
      path: '/rate-driver',
      builder: (_, state) => RateDriverScreen(
        rideId: state.uri.queryParameters['rideId'] ?? '',
        driverId: state.uri.queryParameters['driverId'] ?? '',
        driverName: state.uri.queryParameters['driverName'] ?? 'Driver',
      ),
    ),
    GoRoute(
      path: '/rate-customer',
      builder: (_, state) => RateCustomerScreen(
        rideId: state.uri.queryParameters['rideId'] ?? '',
        customerId: state.uri.queryParameters['customerId'] ?? '',
        customerName: state.uri.queryParameters['customerName'] ?? 'Customer',
      ),
    ),
  ],
);
