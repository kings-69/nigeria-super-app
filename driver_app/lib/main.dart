import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/gestures.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'services/driver_notification_service.dart';
import 'theme/app_theme.dart';
import 'theme/theme_provider.dart';
import 'utils/driver_router.dart';
import 'widgets/app_back_navigation_scope.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  GestureBinding.instance.resamplingEnabled = false;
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
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const DriverApp(),
    ),
  );
}

class DriverApp extends StatefulWidget {
  const DriverApp({super.key});

  static DriverAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<DriverAppState>();

  @override
  State<DriverApp> createState() => DriverAppState();
}

class DriverAppState extends State<DriverApp> {
  bool get isDark => context.read<ThemeProvider>().themeMode == ThemeMode.dark;

  Future<void> toggleTheme() async {
    final provider = context.read<ThemeProvider>();
    await provider.setTheme(
      provider.themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp.router(
          title: 'RideApp Driver',
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeProvider.themeMode,
          routerConfig: driverRouter,
          builder: (context, child) => AppBackNavigationScope(
            child: child ?? const SizedBox.shrink(),
          ),
          scrollBehavior: const MaterialScrollBehavior().copyWith(
            dragDevices: {
              PointerDeviceKind.mouse,
              PointerDeviceKind.touch,
              PointerDeviceKind.trackpad,
            },
          ),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
