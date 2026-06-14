import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'firebase_options.dart';
import 'screens/admin_shell.dart' deferred as admin_shell;
import 'screens/login_screen.dart';
import 'widgets/deferred_screen.dart';
import 'widgets/skeletons.dart';
import 'services/admin_service.dart';
import 'theme/app_theme.dart';
import 'theme/theme_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform);
  } else {
    Firebase.app();
  }
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: false,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const AdminApp(),
    ),
  );
}

final _router = GoRouter(
  initialLocation: '/login',
  redirect: (context, state) async {
    final isLogin = state.matchedLocation == '/login';
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return isLogin ? null : '/login';
    final isAdmin = await AdminService.isAdmin(user.uid);
    if (!isAdmin) {
      await AdminService.logout();
      return '/login';
    }
    if (isLogin) return '/dashboard';
    return null;
  },
  routes: [
    GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
    GoRoute(
      path: '/dashboard',
      builder: (_, __) => DeferredScreen(
        loadLibrary: admin_shell.loadLibrary,
        placeholder: const Scaffold(body: DashboardSkeleton()),
        builder: (_) => admin_shell.AdminShell(),
      ),
    ),
  ],
);

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, _) {
        return MaterialApp.router(
          title: 'Admin Dashboard',
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: themeProvider.themeMode,
          routerConfig: _router,
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
