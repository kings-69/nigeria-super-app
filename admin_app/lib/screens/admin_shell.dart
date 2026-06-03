import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/admin_service.dart';
import '../theme/admin_theme.dart';
import 'dashboard_screen.dart';
import 'driver_approval_screen.dart';
import 'user_management_screen.dart';
import 'live_rides_screen.dart';
import 'fare_management_screen.dart';
import 'promo_codes_screen.dart';
import 'support_tickets_screen.dart';
import 'analytics_screen.dart';
import 'logs_screen.dart';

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

  static const _screens = [
    DashboardScreen(),
    DriverApprovalScreen(),
    UserManagementScreen(),
    LiveRidesScreen(),
    FareManagementScreen(),
    PromoCodesScreen(),
    SupportTicketsScreen(),
    AnalyticsScreen(),
    LogsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    // Auto-collapse on smaller screens
    final sidebarWidth =
        (width < 900 || _collapsed) ? kSidebarCollapsed : kSidebarWidth;
    final showLabels = sidebarWidth == kSidebarWidth;

    return Scaffold(
      backgroundColor: kBg,
      body: Row(
        children: [
          // Sidebar
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: sidebarWidth,
            color: kSurface,
            child: Column(
              children: [
                // Logo
                Container(
                  height: 60,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: const BoxDecoration(
                    border:
                        Border(bottom: BorderSide(color: kBorder, width: 0.5)),
                  ),
                  child: Row(children: [
                    Container(
                      width: 32,
                      height: 32,
                      decoration: BoxDecoration(
                          color: kPrimary,
                          borderRadius: BorderRadius.circular(8)),
                      child: const Icon(Icons.admin_panel_settings,
                          color: Colors.white, size: 18),
                    ),
                    if (showLabels) ...[
                      const SizedBox(width: 10),
                      const Text('Admin',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 15)),
                    ],
                    const Spacer(),
                    if (showLabels)
                      IconButton(
                        onPressed: () => setState(() => _collapsed = true),
                        icon: const Icon(Icons.chevron_left,
                            color: kTextSec, size: 18),
                        padding: EdgeInsets.zero,
                      ),
                  ]),
                ),
                if (!showLabels)
                  IconButton(
                    onPressed: () => setState(() => _collapsed = false),
                    icon: const Icon(Icons.chevron_right,
                        color: kTextSec, size: 18),
                  ),
                // Nav items
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    itemCount: _items.length,
                    itemBuilder: (_, i) {
                      final selected = _selected == i;
                      return Tooltip(
                        message: showLabels ? '' : _items[i].$2,
                        child: InkWell(
                          onTap: () => setState(() => _selected = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            margin: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            padding: EdgeInsets.symmetric(
                                horizontal: showLabels ? 12 : 0, vertical: 10),
                            decoration: BoxDecoration(
                              color: selected
                                  ? kPrimary.withValues(alpha: 0.15)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              mainAxisAlignment: showLabels
                                  ? MainAxisAlignment.start
                                  : MainAxisAlignment.center,
                              children: [
                                Icon(_items[i].$1,
                                    color: selected ? kPrimary : kTextSec,
                                    size: 20),
                                if (showLabels) ...[
                                  const SizedBox(width: 10),
                                  Text(_items[i].$2,
                                      style: TextStyle(
                                        color: selected ? kPrimary : kTextSec,
                                        fontSize: 13,
                                        fontWeight: selected
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                      )),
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
          // Main content
          Expanded(
            child: Column(
              children: [
                // Top bar
                Container(
                  height: 60,
                  decoration: const BoxDecoration(
                    color: kSurface,
                    border:
                        Border(bottom: BorderSide(color: kBorder, width: 0.5)),
                  ),
                  child: LayoutBuilder(builder: (context, constraints) {
                    final compact = constraints.maxWidth < 440;
                    return Padding(
                      padding:
                          EdgeInsets.symmetric(horizontal: compact ? 8 : 20),
                      child: Row(children: [
                        Expanded(
                          child: Text(
                            _items[_selected].$2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (!compact) ...[
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              AdminService.currentUser?.email ?? '',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: kTextSec, fontSize: 12),
                            ),
                          ),
                        ],
                        SizedBox(width: compact ? 4 : 12),
                        if (compact)
                          IconButton(
                            tooltip: 'Logout',
                            onPressed: _logout,
                            icon:
                                const Icon(Icons.logout, size: 16, color: kRed),
                          )
                        else
                          TextButton.icon(
                            onPressed: _logout,
                            icon:
                                const Icon(Icons.logout, size: 16, color: kRed),
                            label: const Text('Logout',
                                style: TextStyle(color: kRed, fontSize: 12)),
                          ),
                      ]),
                    );
                  }),
                ),
                // Screen content
                Expanded(child: _screens[_selected]),
              ],
            ),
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
