import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart'
    show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';
import 'package:shared/shared.dart';
import 'utils/router.dart';
import 'services/notification_service.dart';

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
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
    await NotificationService.initialize();
  }

  final themeMode = await ThemePreference.load();
  runApp(CustomerApp(initialThemeMode: themeMode));
}

class CustomerApp extends StatefulWidget {
  final ThemeMode initialThemeMode;
  const CustomerApp({super.key, required this.initialThemeMode});

  static CustomerAppState? of(BuildContext context) =>
      context.findAncestorStateOfType<CustomerAppState>();

  @override
  State<CustomerApp> createState() => CustomerAppState();
}

class CustomerAppState extends State<CustomerApp> {
  late ThemeMode _themeMode;

  @override
  void initState() {
    super.initState();
    _themeMode = widget.initialThemeMode;
  }

  void setThemeMode(ThemeMode mode) {
    setState(() => _themeMode = mode);
    ThemePreference.save(mode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'RideApp',
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: _themeMode,
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}
