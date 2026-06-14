import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../shared/app_colors.dart';

class CustomerShell extends StatefulWidget {
  const CustomerShell({super.key});
  @override
  State<CustomerShell> createState() => _CustomerShellState();
}

class _CustomerShellState extends State<CustomerShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldExit = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Exit App'),
            content: const Text('Are you sure you want to exit?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Exit'),
              ),
            ],
          ),
        );
        if (shouldExit == true) SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(child: _buildTab()),
              _buildBottomNav(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab() {
    switch (_tab) {
      case 1:
        return const _PlaceholderTab(
            icon: Icons.history_rounded,
            title: 'Trips',
            sub: 'Your trip history');
      case 2:
        return const _PlaceholderTab(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Wallet',
            sub: 'Manage your balance');
      case 3:
        return _buildProfile();
      default:
        return _buildHome();
    }
  }

  Widget _buildHome() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Good day,',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 13)),
                  Text('Customer',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.w600)),
                ]),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.accent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Center(
                  child: Text('C',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold))),
            ),
          ]),
          const SizedBox(height: 24),
          Container(
            height: 180,
            decoration: BoxDecoration(
                color: AppColors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border, width: 0.5)),
            child: const Center(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                  Icon(Icons.map_outlined, color: AppColors.primary, size: 40),
                  SizedBox(height: 8),
                  Text('Map — add Google Maps API key',
                      style: TextStyle(
                          color: AppColors.textSecondary, fontSize: 12)),
                ])),
          ),
          const SizedBox(height: 16),
          const TextField(
            decoration: InputDecoration(
              labelText: 'Pickup location',
              prefixIcon: Icon(Icons.my_location, color: AppColors.accent),
            ),
          ),
          const SizedBox(height: 10),
          const TextField(
            decoration: InputDecoration(
              labelText: 'Where to?',
              prefixIcon: Icon(Icons.location_on, color: AppColors.primary),
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('Select pickup and destination first')),
            ),
            child: const Text('Find a Ride'),
          ),
        ],
      ),
    );
  }

  Widget _buildProfile() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.accent],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20),
          ),
          child: const Center(
              child: Text('C',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 28,
                      fontWeight: FontWeight.bold))),
        ),
        const SizedBox(height: 12),
        const Text('Customer',
            style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 32),
        _ProfileTile(
            icon: Icons.history,
            label: 'Trip History',
            onTap: () => setState(() => _tab = 1)),
        _ProfileTile(
            icon: Icons.account_balance_wallet_outlined,
            label: 'Wallet',
            onTap: () => setState(() => _tab = 2)),
        _ProfileTile(
            icon: Icons.help_outline, label: 'Help & Support', onTap: () {}),
        _ProfileTile(
            icon: Icons.privacy_tip_outlined,
            label: 'Privacy Policy',
            onTap: () {}),
        const SizedBox(height: 12),
        _ProfileTile(
          icon: Icons.logout,
          label: 'Logout',
          color: AppColors.red,
          onTap: () async {
            final router = GoRouter.of(context);
            await FirebaseAuth.instance.signOut();
            router.go('/landing');
          },
        ),
      ]),
    );
  }

  Widget _buildBottomNav() {
    final tabs = [
      (Icons.home_rounded, 'Home'),
      (Icons.history_rounded, 'Trips'),
      (Icons.account_balance_wallet_outlined, 'Wallet'),
      (Icons.person_outline_rounded, 'Profile'),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(tabs.length, (i) {
          final selected = _tab == i;
          return GestureDetector(
            onTap: () => setState(() => _tab = i),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.primary.withValues(alpha: 0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(tabs[i].$1,
                    color:
                        selected ? AppColors.primary : AppColors.textSecondary,
                    size: 22),
              ),
              const SizedBox(height: 2),
              Text(tabs[i].$2,
                  style: TextStyle(
                    color:
                        selected ? AppColors.primary : AppColors.textSecondary,
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  )),
            ]),
          );
        }),
      ),
    );
  }
}

class _PlaceholderTab extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;
  const _PlaceholderTab(
      {required this.icon, required this.title, required this.sub});
  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: AppColors.primary, size: 56),
          const SizedBox(height: 16),
          Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(sub,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 14)),
        ]),
      );
}

class _ProfileTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  const _ProfileTile(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.color});
  @override
  Widget build(BuildContext context) => ListTile(
        onTap: onTap,
        leading: Icon(icon, color: color ?? AppColors.textSecondary, size: 20),
        title: Text(label,
            style: TextStyle(color: color ?? Colors.white, fontSize: 14)),
        trailing: color == null
            ? const Icon(Icons.chevron_right,
                color: AppColors.textSecondary, size: 18)
            : null,
      );
}
