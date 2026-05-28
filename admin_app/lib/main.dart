import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'firebase_options.dart';
import 'theme/admin_theme.dart';
import 'screens/login_screen.dart';
import 'screens/admin_shell.dart';
import 'services/admin_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Admin dashboard is web-only — persistence not needed, but set for consistency
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled:
        false, // web persistence uses IndexedDB, disable for admin
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
  runApp(const AdminApp());
}

// Set to true by dev bypass login
bool adminDevSession = false;

final _router = GoRouter(
  initialLocation: '/login',
  redirect: (context, state) async {
    final isLogin = state.matchedLocation == '/login';
    if (adminDevSession) return isLogin ? '/dashboard' : null;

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
    GoRoute(path: '/dashboard', builder: (_, __) => const AdminShell()),
  ],
);

class AdminApp extends StatelessWidget {
  const AdminApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Admin Dashboard',
      theme: adminTheme(),
      routerConfig: _router,
      debugShowCheckedModeBanner: false,
    );
  }
}
