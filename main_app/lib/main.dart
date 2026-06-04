import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/material.dart';
import 'firebase_options.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/redirect_screen.dart';
import 'screens/role_selection_screen.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

bool get _isFirebaseSupported =>
    kIsWeb ||
    defaultTargetPlatform == TargetPlatform.android ||
    defaultTargetPlatform == TargetPlatform.iOS;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (_isFirebaseSupported) {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
    FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
        cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED);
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
        initialRoute: '/',
        routes: {
          '/': (_) => const SplashScreen(),
          '/onboarding': (_) => const OnboardingScreen(),
          '/role': (_) => const RoleSelectionScreen(),
          '/customer': (_) => const RedirectScreen(role: 'customer'),
          '/driver': (_) => const RedirectScreen(role: 'driver'),
        },
        onGenerateRoute: (settings) {
          if (settings.name == '/auth') {
            final role = settings.arguments as String? ?? 'customer';
            return MaterialPageRoute(builder: (_) => AuthScreen(role: role));
          }
          return null;
        },
      );
}
