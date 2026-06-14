import '../screens/profile/personal_info_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';
import '../theme/theme_provider.dart';
import '../widgets/glass_card.dart';
import '../widgets/skeletons.dart';
import 'legal/privacy_screen.dart';
import 'legal/terms_screen.dart';
import 'notifications_screen.dart';
import 'payment/payment_methods_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _locationSharing = true;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadToggles();
  }

  Future<void> _loadToggles() async {
    await Future.delayed(const Duration(milliseconds: 500));
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _locationSharing = prefs.getBool('settings_location_sharing') ?? true;
      _isLoading = false;
    });
  }

  Future<void> _setToggle(String key, bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(key, value);
  }

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final primaryText = Theme.of(context).colorScheme.onSurface;

    if (_isLoading) {
      return const Scaffold(
        body: SafeArea(child: SettingsScreenSkeleton()),
      );
    }

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
                child: Text('Settings',
                    style: GoogleFonts.plusJakartaSans(
                        color: primaryText,
                        fontSize: 28,
                        fontWeight: FontWeight.w800)),
              ),
              _SectionLabel('APPEARANCE'),
              GlassCard(
                margin: const EdgeInsets.fromLTRB(20, 0, 20, 0),
                borderRadius: 20,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Consumer<ThemeProvider>(
                  builder: (context, themeProvider, _) => Row(
                    children: [
                      _ThemeChoice(
                          label: 'Dark',
                          icon: 'moon',
                          selected: themeProvider.themeMode == ThemeMode.dark,
                          onTap: () => themeProvider.setTheme(ThemeMode.dark)),
                      const SizedBox(width: 8),
                      _ThemeChoice(
                          label: 'Light',
                          icon: 'sun',
                          selected: themeProvider.themeMode == ThemeMode.light,
                          onTap: () => themeProvider.setTheme(ThemeMode.light)),
                      const SizedBox(width: 8),
                      _ThemeChoice(
                          label: 'System',
                          icon: 'phone',
                          selected: themeProvider.themeMode == ThemeMode.system,
                          onTap: () =>
                              themeProvider.setTheme(ThemeMode.system)),
                    ],
                  ),
                ),
              ),
              _SectionLabel('ACCOUNT', top: 22),
              GlassCard(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                borderRadius: 20,
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _SettingsRow(
                        icon: Icons.person_outline,
                        title: 'Personal Info',
                        onTap: () => _push(const PersonalInfoScreen())),
                    _SettingsRow(
                        icon: Icons.credit_card_outlined,
                        title: 'Payment Methods',
                        onTap: () => _push(const PaymentMethodsScreen())),
                    _SettingsRow(
                        icon: Icons.notifications_none,
                        title: 'Notifications',
                        onTap: () => _push(const NotificationsScreen())),
                  ],
                ),
              ),
              _SectionLabel('PRIVACY & SAFETY', top: 22),
              GlassCard(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                borderRadius: 20,
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _SettingsRow(
                        icon: Icons.lock_outline,
                        title: 'Privacy Settings',
                        onTap: () => _push(const PrivacyScreen())),
                    _SettingsRow(
                        icon: Icons.shield_outlined,
                        title: 'Safety Checkup',
                        subtitle: '1 of 7 complete',
                        onTap: () => _snack('Coming soon')),
                    _SettingsRow(
                      icon: Icons.location_on_outlined,
                      title: 'Location Sharing',
                      trailing: Switch(
                        value: _locationSharing,
                        activeThumbColor: Theme.of(context).colorScheme.primary,
                        onChanged: (value) {
                          setState(() => _locationSharing = value);
                          _setToggle('settings_location_sharing', value);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              _SectionLabel('SUPPORT', top: 22),
              GlassCard(
                margin: const EdgeInsets.symmetric(horizontal: 20),
                borderRadius: 20,
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    _SettingsRow(
                        icon: Icons.help_outline,
                        title: 'Help Center',
                        onTap: () =>
                            _snack('Contact us at support@rideapp.ng')),
                    _SettingsRow(
                        icon: Icons.star_outline,
                        title: 'Rate the App',
                        onTap: () => _snack('Thank you! Rating coming soon')),
                    _SettingsRow(
                        icon: Icons.description_outlined,
                        title: 'Terms of Use',
                        onTap: () => _push(const TermsScreen())),
                    _SettingsRow(
                        icon: Icons.logout,
                        title: 'Sign Out',
                        danger: true,
                        onTap: _signOut),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                    'RideApp settings are stored locally on this device.',
                    style: GoogleFonts.plusJakartaSans(
                        color: glass.textSecondary, fontSize: 11)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _push(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  void _snack(String message) => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(message)));

  Future<void> _signOut() async {
    await FirebaseAuth.instance.signOut();
    if (mounted) context.go('/login');
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final double top;

  const _SectionLabel(this.text, {this.top = 0});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    return Padding(
      padding: EdgeInsets.fromLTRB(20, top, 20, 8),
      child: Text(text,
          style: GoogleFonts.plusJakartaSans(
              color: glass.textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.5)),
    );
  }
}

class _ThemeChoice extends StatelessWidget {
  final String label;
  final String icon;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeChoice(
      {required this.label,
      required this.icon,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final primaryText = Theme.of(context).colorScheme.onSurface;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color:
                selected ? accent.withValues(alpha: 0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: selected ? Border.all(color: accent) : null,
          ),
          child: Text('${_iconText(icon)} $label',
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                  color:
                      selected ? accent : primaryText.withValues(alpha: 0.82),
                  fontSize: 12,
                  fontWeight: FontWeight.w800)),
        ),
      ),
    );
  }

  String _iconText(String value) =>
      switch (value) { 'sun' => '☀', 'phone' => '▣', _ => '☾' };
}

class _SettingsRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool danger;

  const _SettingsRow(
      {required this.icon,
      required this.title,
      this.subtitle,
      this.trailing,
      this.onTap,
      this.danger = false});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final color = danger ? const Color(0xFFFF3B30) : glass.textSecondary;
    final titleColor = danger
        ? const Color(0xFFFF3B30)
        : Theme.of(context).colorScheme.onSurface;
    return Material(
      color: Colors.transparent,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: glass.glassBorder)),
          child: Icon(icon, size: 20, color: color),
        ),
        title: Text(title,
            style: GoogleFonts.plusJakartaSans(
                color: titleColor, fontSize: 14, fontWeight: FontWeight.w500)),
        subtitle: subtitle == null
            ? null
            : Text(subtitle!,
                style: GoogleFonts.plusJakartaSans(
                    color: glass.textSecondary, fontSize: 11)),
        trailing:
            trailing ?? Icon(Icons.chevron_right, color: glass.textSecondary),
      ),
    );
  }
}
