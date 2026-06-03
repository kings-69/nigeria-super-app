import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';
import '../../main.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final appState = DriverApp.of(context);
    final isDark = appState?.isDark ?? true;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                _SectionHeader(label: 'Appearance'),
                _SettingsTile(
                  icon: isDark
                      ? Icons.dark_mode_rounded
                      : Icons.light_mode_rounded,
                  title: 'Dark Mode',
                  trailing: Switch(
                    value: isDark,
                    activeThumbColor: cs.primary,
                    onChanged: (_) => appState?.toggleTheme(),
                  ),
                ),
                const SizedBox(height: 24),
                _SectionHeader(label: 'Account'),
                _SettingsTile(
                  icon: Icons.logout_rounded,
                  title: 'Sign Out',
                  iconColor: cs.appRed,
                  titleColor: cs.appRed,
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
}

class _SectionHeader extends StatelessWidget {
  final String label;
  const _SectionHeader({required this.label});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(label,
            style: TextStyle(
              color: Theme.of(context).colorScheme.textSecondary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            )),
      );
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? titleColor;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.trailing,
    this.onTap,
    this.iconColor,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: cs.card,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: cs.border, width: 0.5),
        ),
        child: ListTile(
          leading: Icon(icon, color: iconColor ?? cs.primary, size: 22),
          title: Text(title,
              style: TextStyle(
                color: titleColor ?? cs.onSurface,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              )),
          trailing: trailing ??
              (onTap != null
                  ? Icon(Icons.chevron_right, color: cs.textSecondary, size: 18)
                  : null),
          onTap: onTap,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
    );
  }
}
