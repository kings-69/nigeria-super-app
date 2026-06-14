import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../services/admin_service.dart';
import '../theme/app_theme.dart';
import '../theme/admin_theme.dart';
import '../theme/theme_provider.dart';
import '../widgets/glass_card.dart';
import '../widgets/deferred_screen.dart';
import '../widgets/skeletons.dart';
import 'analytics_screen.dart' deferred as analytics_screen;
import 'dashboard_screen.dart' deferred as dashboard_screen;
import 'driver_approval_screen.dart' deferred as driver_approval_screen;
import 'fare_management_screen.dart' deferred as fare_management_screen;
import 'live_rides_screen.dart' deferred as live_rides_screen;
import 'logs_screen.dart' deferred as logs_screen;
import 'promo_codes_screen.dart' deferred as promo_codes_screen;
import 'support_tickets_screen.dart' deferred as support_tickets_screen;
import 'user_management_screen.dart' deferred as user_management_screen;

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  int _selected = 0;
  bool _collapsed = false;

  static const _items = [
    (Icons.dashboard_outlined, 'Dashboard'),
    (Icons.how_to_reg_outlined, 'Driver Approvals'),
    (Icons.people_outline, 'Users'),
    (Icons.directions_car_outlined, 'Live Rides'),
    (Icons.payments_outlined, 'Fares'),
    (Icons.local_offer_outlined, 'Promo Codes'),
    (Icons.support_agent_outlined, 'Support'),
    (Icons.bar_chart_rounded, 'Analytics'),
    (Icons.bug_report_outlined, 'Logs'),
  ];

  static final List<Widget Function()> _screens = [
    () => DeferredScreen(
        loadLibrary: dashboard_screen.loadLibrary,
        placeholder: const DashboardSkeleton(),
        builder: (_) => dashboard_screen.DashboardScreen()),
    () => DeferredScreen(
        loadLibrary: driver_approval_screen.loadLibrary,
        placeholder: const DriverListSkeleton(),
        builder: (_) => driver_approval_screen.DriverApprovalScreen()),
    () => DeferredScreen(
        loadLibrary: user_management_screen.loadLibrary,
        placeholder: const DashboardSkeleton(),
        builder: (_) => user_management_screen.UserManagementScreen()),
    () => DeferredScreen(
        loadLibrary: live_rides_screen.loadLibrary,
        placeholder: const DashboardSkeleton(),
        builder: (_) => live_rides_screen.LiveRidesScreen()),
    () => DeferredScreen(
        loadLibrary: fare_management_screen.loadLibrary,
        placeholder: const DashboardSkeleton(),
        builder: (_) => fare_management_screen.FareManagementScreen()),
    () => DeferredScreen(
        loadLibrary: promo_codes_screen.loadLibrary,
        placeholder: const DashboardSkeleton(),
        builder: (_) => promo_codes_screen.PromoCodesScreen()),
    () => DeferredScreen(
        loadLibrary: support_tickets_screen.loadLibrary,
        placeholder: const DashboardSkeleton(),
        builder: (_) => support_tickets_screen.SupportTicketsScreen()),
    () => DeferredScreen(
        loadLibrary: analytics_screen.loadLibrary,
        placeholder: const DashboardSkeleton(),
        builder: (_) => analytics_screen.AnalyticsScreen()),
    () => DeferredScreen(
        loadLibrary: logs_screen.loadLibrary,
        placeholder: const DashboardSkeleton(),
        builder: (_) => logs_screen.LogsScreen()),
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final sidebarWidth =
        (width < 900 || _collapsed) ? kSidebarCollapsed : kSidebarWidth;
    final showLabels = sidebarWidth == kSidebarWidth;
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    final amber = Theme.of(context).colorScheme.primary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Stack(
        children: [
          if (isDark) ...[
            Positioned(
              top: -80,
              left: -80,
              child:
                  _BlurCircle(size: 220, color: amber.withValues(alpha: 0.08)),
            ),
            const Positioned(
              right: -70,
              bottom: 80,
              child: _BlurCircle(size: 180, color: Color(0x147B5EA7)),
            ),
          ],
          Row(
            children: [
              Padding(
                padding: const EdgeInsets.all(14),
                child: SizedBox(
                  width: sidebarWidth,
                  child: GlassCard(
                    borderRadius: 28,
                    padding: EdgeInsets.zero,
                    child: Column(
                      children: [
                        SizedBox(
                          height: 64,
                          child: Row(
                            children: [
                              const SizedBox(width: 14),
                              Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: amber,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(Icons.admin_panel_settings,
                                    color: Colors.black, size: 19),
                              ),
                              if (showLabels) ...[
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Admin',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: text,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  onPressed: () =>
                                      setState(() => _collapsed = true),
                                  icon: Icon(Icons.chevron_left,
                                      color: glass.textSecondary, size: 18),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (!showLabels)
                          IconButton(
                            onPressed: () => setState(() => _collapsed = false),
                            icon: Icon(Icons.chevron_right,
                                color: glass.textSecondary, size: 18),
                          ),
                        Expanded(
                          child: ListView.builder(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            itemCount: _items.length,
                            itemBuilder: (_, index) {
                              final selected = _selected == index;
                              return Tooltip(
                                message: showLabels ? '' : _items[index].$2,
                                child: GestureDetector(
                                  onTap: () =>
                                      setState(() => _selected = index),
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    padding: EdgeInsets.symmetric(
                                        horizontal: showLabels ? 12 : 0,
                                        vertical: 11),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? amber.withValues(alpha: 0.14)
                                          : Colors.transparent,
                                      borderRadius: BorderRadius.circular(16),
                                      border: selected
                                          ? Border.all(
                                              color:
                                                  amber.withValues(alpha: 0.28))
                                          : null,
                                    ),
                                    child: Row(
                                      mainAxisAlignment: showLabels
                                          ? MainAxisAlignment.start
                                          : MainAxisAlignment.center,
                                      children: [
                                        Icon(_items[index].$1,
                                            color: selected
                                                ? amber
                                                : glass.textSecondary,
                                            size: 20),
                                        if (showLabels) ...[
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              _items[index].$2,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style:
                                                  GoogleFonts.plusJakartaSans(
                                                color: selected
                                                    ? amber
                                                    : glass.textSecondary,
                                                fontSize: 13,
                                                fontWeight: selected
                                                    ? FontWeight.w800
                                                    : FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(0, 14, 14, 0),
                      child: GlassCard(
                        borderRadius: 24,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 18, vertical: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _items[_selected].$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                  color: text,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              AdminService.currentUser?.email ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                color: glass.textSecondary,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Consumer<ThemeProvider>(
                              builder: (context, provider, _) => IconButton(
                                tooltip: 'Toggle theme',
                                onPressed: () => provider.setTheme(
                                  provider.themeMode == ThemeMode.dark
                                      ? ThemeMode.light
                                      : ThemeMode.dark,
                                ),
                                icon: Icon(
                                  provider.themeMode == ThemeMode.dark
                                      ? Icons.dark_mode_rounded
                                      : Icons.light_mode_rounded,
                                  color: amber,
                                  size: 18,
                                ),
                              ),
                            ),
                            TextButton.icon(
                              onPressed: _logout,
                              icon: const Icon(Icons.logout,
                                  size: 16, color: kRed),
                              label: Text('Logout',
                                  style: GoogleFonts.plusJakartaSans(
                                      color: kRed,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700)),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(0, 14, 14, 14),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(24),
                          child: _screens[_selected](),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _logout() async {
    final router = GoRouter.of(context);
    await AdminService.logout();
    router.go('/login');
  }
}

class _BlurCircle extends StatelessWidget {
  final double size;
  final Color color;

  const _BlurCircle({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
