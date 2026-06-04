import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../theme/theme_provider.dart';
import '../widgets/glass_card.dart';
import 'legal/privacy_screen.dart';
import 'legal/terms_screen.dart';
import 'notifications_screen.dart';
import 'payment/bank_account_screen.dart';
import 'profile/driver_profile_screen.dart';
import 'support/support_screen.dart';

class SettingsScreen extends StatelessWidget {
  final bool showBackButton;
  const SettingsScreen({super.key, this.showBackButton = false});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              children: [
                Row(children: [
                  if (showBackButton)
                    IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(Icons.arrow_back_ios_new,
                            color: text, size: 20)),
                  Expanded(
                      child: Text('Settings',
                          style: GoogleFonts.plusJakartaSans(
                              color: text,
                              fontSize: 28,
                              fontWeight: FontWeight.w800))),
                ]),
                const SizedBox(height: 22),
                const _SectionLabel('APPEARANCE'),
                GlassCard(
                    borderRadius: 20,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    child: Consumer<ThemeProvider>(
                        builder: (context, provider, _) => Row(children: [
                              _ThemeChoice(
                                  label: 'Dark',
                                  selected:
                                      provider.themeMode == ThemeMode.dark,
                                  onTap: () =>
                                      provider.setTheme(ThemeMode.dark)),
                              const SizedBox(width: 8),
                              _ThemeChoice(
                                  label: 'Light',
                                  selected:
                                      provider.themeMode == ThemeMode.light,
                                  onTap: () =>
                                      provider.setTheme(ThemeMode.light)),
                              const SizedBox(width: 8),
                              _ThemeChoice(
                                  label: 'System',
                                  selected:
                                      provider.themeMode == ThemeMode.system,
                                  onTap: () =>
                                      provider.setTheme(ThemeMode.system)),
                            ]))),
                const SizedBox(height: 22),
                const _SectionLabel('ACCOUNT'),
                GlassCard(
                    borderRadius: 20,
                    padding: EdgeInsets.zero,
                    child: Column(children: [
                      _SettingsRow(
                          icon: Icons.person_outline,
                          title: 'Personal Info',
                          onTap: () =>
                              _push(context, const DriverProfileScreen())),
                      _SettingsRow(
                          icon: Icons.directions_car_outlined,
                          title: 'Vehicle Info',
                          onTap: () => _snack(context,
                              'Contact support to update vehicle info')),
                      _SettingsRow(
                          icon: Icons.account_balance_outlined,
                          title: 'Bank Account',
                          onTap: () =>
                              _push(context, const BankAccountScreen())),
                      _SettingsRow(
                          icon: Icons.notifications_none,
                          title: 'Notifications',
                          onTap: () =>
                              _push(context, const NotificationsScreen())),
                    ])),
                const SizedBox(height: 22),
                const _SectionLabel('EARNINGS'),
                GlassCard(
                    borderRadius: 20,
                    padding: EdgeInsets.zero,
                    child: Column(children: [
                      _SettingsRow(
                          icon: Icons.history,
                          title: 'Withdrawal History',
                          onTap: () => _snack(context,
                              'Open Earnings to view transaction history')),
                      _SettingsRow(
                          icon: Icons.info_outline,
                          title: 'Commission Info',
                          onTap: () => _dialog(context, 'Commission Info',
                              'RideApp retains a 15% service fee from every completed trip. Your earnings screen shows net earnings after commission.')),
                      _SettingsRow(
                          icon: Icons.account_balance_wallet,
                          title: 'Minimum Withdrawal',
                          onTap: () => _dialog(context, 'Minimum Withdrawal',
                              'Minimum withdrawal is ₦1,000.')),
                    ])),
                const SizedBox(height: 22),
                const _SectionLabel('SUPPORT'),
                GlassCard(
                    borderRadius: 20,
                    padding: EdgeInsets.zero,
                    child: Column(children: [
                      _SettingsRow(
                          icon: Icons.help_outline,
                          title: 'Help Center',
                          onTap: () => _snack(context, 'support@rideapp.ng')),
                      _SettingsRow(
                          icon: Icons.support_agent_outlined,
                          title: 'Support Chat',
                          onTap: () => _push(context, const SupportScreen())),
                      _SettingsRow(
                          icon: Icons.description_outlined,
                          title: 'Terms of Use',
                          onTap: () => _push(context, const TermsScreen())),
                      _SettingsRow(
                          icon: Icons.privacy_tip_outlined,
                          title: 'Privacy Policy',
                          onTap: () => _push(context, const PrivacyScreen())),
                      _SettingsRow(
                          icon: Icons.star_outline,
                          title: 'Rate the App',
                          onTap: () => _snack(context, 'Coming soon')),
                    ])),
                const SizedBox(height: 22),
                const _SectionLabel('DANGER'),
                GlassCard(
                    borderRadius: 20,
                    padding: EdgeInsets.zero,
                    borderColor: AppTheme.danger.withValues(alpha: 0.2),
                    child: Column(children: [
                      _SettingsRow(
                          icon: Icons.pause_circle_outline,
                          title: 'Go Offline & Take a Break',
                          iconColor: AppTheme.amber,
                          onTap: () => _snack(context,
                              'Go offline from the Home screen toggle')),
                      _SettingsRow(
                          icon: Icons.logout,
                          title: 'Sign Out',
                          danger: true,
                          onTap: () async {
                            await FirebaseAuth.instance.signOut();
                            if (context.mounted) context.go('/login');
                          }),
                    ])),
                const SizedBox(height: 12),
                Text('Driver settings are synced securely where required.',
                    style: GoogleFonts.plusJakartaSans(
                        color: glass.textSecondary, fontSize: 11)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _push(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  void _snack(BuildContext context, String message) =>
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
  void _dialog(BuildContext context, String title, String message) =>
      showDialog<void>(
          context: context,
          builder: (_) => AlertDialog(
                  title: Text(title),
                  content: Text(message),
                  actions: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('OK'))
                  ]));
}

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(text,
          style: GoogleFonts.plusJakartaSans(
              color: Theme.of(context).extension<GlassTheme>()!.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5)));
}

class _ThemeChoice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _ThemeChoice(
      {required this.label, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final green = Theme.of(context).colorScheme.primary;
    final text = Theme.of(context).colorScheme.onSurface;
    return Expanded(
        child: GestureDetector(
            onTap: onTap,
            child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                decoration: BoxDecoration(
                    color: selected
                        ? green.withValues(alpha: 0.1)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    border: selected ? Border.all(color: green) : null),
                child: Text(label,
                    textAlign: TextAlign.center,
                    style: GoogleFonts.plusJakartaSans(
                        color: selected ? green : text.withValues(alpha: 0.82),
                        fontSize: 12,
                        fontWeight: FontWeight.w800)))));
  }
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback? onTap;
  final bool danger;
  final Color? iconColor;
  const _SettingsRow(
      {required this.icon,
      required this.title,
      this.onTap,
      this.danger = false,
      this.iconColor});
  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final titleColor =
        danger ? AppTheme.danger : Theme.of(context).colorScheme.onSurface;
    final color = iconColor ?? (danger ? AppTheme.danger : glass.textSecondary);
    return Material(
        color: Colors.transparent,
        child: ListTile(
          onTap: onTap,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                  color: Theme.of(context).cardColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: glass.glassBorder)),
              child: Icon(icon, size: 20, color: color)),
          title: Text(title,
              style: GoogleFonts.plusJakartaSans(
                  color: titleColor,
                  fontSize: 14,
                  fontWeight: FontWeight.w600)),
          trailing: Icon(Icons.chevron_right, color: glass.textSecondary),
        ));
  }
}
