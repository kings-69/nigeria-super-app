import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../theme/app_theme.dart';
import '../../theme/theme_provider.dart';
import '../../widgets/glass_card.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.all(20),
              children: [
                Text('Settings',
                    style: GoogleFonts.plusJakartaSans(
                        color: text,
                        fontSize: 28,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 22),
                _SectionHeader(label: 'APPEARANCE'),
                GlassCard(
                  padding: EdgeInsets.zero,
                  borderRadius: 20,
                  child: Consumer<ThemeProvider>(
                    builder: (context, provider, _) {
                      final isDark = provider.themeMode == ThemeMode.dark;
                      return _SettingsTile(
                        icon: isDark
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        title: 'Dark Mode',
                        trailing: Switch(
                          value: isDark,
                          activeThumbColor:
                              Theme.of(context).colorScheme.primary,
                          onChanged: (_) => provider.setTheme(
                              isDark ? ThemeMode.light : ThemeMode.dark),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 24),
                _SectionHeader(label: 'ACCOUNT'),
                GlassCard(
                  padding: EdgeInsets.zero,
                  borderRadius: 20,
                  child: _SettingsTile(
                    icon: Icons.logout_rounded,
                    title: 'Sign Out',
                    iconColor: const Color(0xFFFF3B30),
                    titleColor: const Color(0xFFFF3B30),
                    onTap: () async {
                      await FirebaseAuth.instance.signOut();
                      if (context.mounted) context.go('/login');
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Text('Driver preferences are stored locally on this device.',
                    style: GoogleFonts.plusJakartaSans(
                        color: glass.textSecondary, fontSize: 11)),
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
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label,
          style: GoogleFonts.plusJakartaSans(
              color: glass.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5)),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final Widget? trailing;
  final VoidCallback? onTap;
  final Color? iconColor;
  final Color? titleColor;

  const _SettingsTile(
      {required this.icon,
      required this.title,
      this.trailing,
      this.onTap,
      this.iconColor,
      this.titleColor});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    return Material(
      color: Colors.transparent,
      child: ListTile(
        leading: Icon(icon,
            color: iconColor ?? Theme.of(context).colorScheme.primary,
            size: 22),
        title: Text(title,
            style: GoogleFonts.plusJakartaSans(
                color: titleColor ?? text,
                fontSize: 14,
                fontWeight: FontWeight.w600)),
        trailing: trailing ??
            (onTap != null
                ? Icon(Icons.chevron_right,
                    color: glass.textSecondary, size: 18)
                : null),
        onTap: onTap,
      ),
    );
  }
}
