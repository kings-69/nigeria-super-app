import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'screens/splash_screen.dart';
import 'screens/auth/auth_screen.dart' deferred as auth_screen;
import 'screens/onboarding_screen.dart' deferred as onboarding_screen;
import 'screens/redirect_screen.dart' deferred as redirect_screen;
import 'screens/role_selection_screen.dart' deferred as role_screen;
import 'theme/app_theme.dart';
import 'widgets/app_back_navigation_scope.dart';
import 'widgets/deferred_screen.dart';
import 'widgets/skeletons.dart';

bool get _isFirebaseSupported =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_isFirebaseSupported) {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform);
    } else {
      Firebase.app();
    }
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  }
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'RideApp Nigeria',
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.dark,
        debugShowCheckedModeBanner: false,
        builder: (context, child) => AppBackNavigationScope(
          child: child ?? const SizedBox.shrink(),
        ),
        initialRoute: '/',
        routes: {
          '/': (_) => const SplashScreen(),
          '/onboarding': (_) => DeferredScreen(
                loadLibrary: onboarding_screen.loadLibrary,
                placeholder: const Scaffold(body: RoleSelectionSkeleton()),
                builder: (_) => onboarding_screen.OnboardingScreen(),
              ),
          '/role': (_) => DeferredScreen(
                loadLibrary: role_screen.loadLibrary,
                placeholder: const Scaffold(body: RoleSelectionSkeleton()),
                builder: (_) => role_screen.RoleSelectionScreen(),
              ),
          '/customer': (_) => DeferredScreen(
                loadLibrary: redirect_screen.loadLibrary,
                placeholder: const Scaffold(body: AuthScreenSkeleton()),
                builder: (_) =>
                    redirect_screen.RedirectScreen(role: 'customer'),
              ),
          '/driver': (_) => DeferredScreen(
                loadLibrary: redirect_screen.loadLibrary,
                placeholder: const Scaffold(body: AuthScreenSkeleton()),
                builder: (_) => redirect_screen.RedirectScreen(role: 'driver'),
              ),
        },
        onGenerateRoute: (settings) {
          if (settings.name == '/auth') {
            final role = settings.arguments as String? ?? 'customer';
            return MaterialPageRoute(
              builder: (_) => DeferredScreen(
                loadLibrary: auth_screen.loadLibrary,
                placeholder: const Scaffold(body: AuthScreenSkeleton()),
                builder: (_) => auth_screen.AuthScreen(role: role),
              ),
            );
          }
          return null;
        },
      );
}
