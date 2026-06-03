import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';
import 'profile/driver_profile_screen.dart';
import 'support/support_screen.dart';

class SettingsScreen extends StatelessWidget {
  final bool showBackButton;
  const SettingsScreen({super.key, this.showBackButton = false});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
        automaticallyImplyLeading: showBackButton,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _SettingsTile(
                  icon: Icons.person_outline_rounded,
                  label: 'Profile',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const DriverProfileScreen()),
                  ),
                ),
                _SettingsTile(
                  icon: Icons.directions_car_outlined,
                  label: 'Vehicle Info',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const _VehicleInfoScreen()),
                  ),
                ),
                _SettingsTile(
                  icon: Icons.notifications_none_rounded,
                  label: 'Notifications',
                  onTap: () => _comingSoon(context),
                ),
                _SettingsTile(
                  icon: Icons.help_outline_rounded,
                  label: 'Help & Support',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const SupportScreen()),
                  ),
                ),
                _SettingsTile(
                  icon: Icons.privacy_tip_outlined,
                  label: 'Privacy Policy',
                  onTap: () => _comingSoon(context),
                ),
                _SettingsTile(
                  icon: Icons.info_outline_rounded,
                  label: 'About',
                  onTap: () => _comingSoon(context),
                ),
                const SizedBox(height: 20),
                _SettingsTile(
                  icon: Icons.logout_rounded,
                  label: 'Logout',
                  color: cs.appRed,
                  onTap: () async {
                    await FirebaseAuth.instance.signOut();
                    if (context.mounted) context.go('/login');
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _comingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Coming soon')),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;

  const _SettingsTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final foreground = color ?? cs.onSurface;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: cs.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: cs.border, width: 0.5),
        ),
        child: ListTile(
          onTap: onTap,
          leading: Icon(icon, color: color ?? cs.primary),
          title: Text(label,
              style: TextStyle(color: foreground, fontWeight: FontWeight.w500)),
          trailing: Icon(Icons.chevron_right_rounded,
              color: color ?? cs.textSecondary),
        ),
      ),
    );
  }
}

class _VehicleInfoScreen extends StatelessWidget {
  const _VehicleInfoScreen();

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('Vehicle Info')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: uid == null
                ? const Center(child: Text('Vehicle information unavailable'))
                : FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                    future: FirebaseFirestore.instance
                        .collection('drivers')
                        .doc(uid)
                        .get(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator());
                      }
                      final data = snapshot.data?.data() ?? {};
                      return ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          _VehicleRow(
                            icon: Icons.directions_car_outlined,
                            label: 'Vehicle Type',
                            value: (data['vehicle_type'] ?? 'Not set')
                                .toString()
                                .toUpperCase(),
                          ),
                          _VehicleRow(
                            icon: Icons.pin_outlined,
                            label: 'Plate Number',
                            value:
                                data['vehicle_plate']?.toString() ?? 'Not set',
                          ),
                        ],
                      );
                    },
                  ),
          ),
        ),
      ),
    );
  }
}

class _VehicleRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _VehicleRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.border, width: 0.5),
      ),
      child: Row(children: [
        Icon(icon, color: cs.primary),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label,
                style: TextStyle(color: cs.textSecondary, fontSize: 12)),
            const SizedBox(height: 3),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
          ]),
        ),
      ]),
    );
  }
}
