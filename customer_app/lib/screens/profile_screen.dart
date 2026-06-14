import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/auth_service.dart';
import '../widgets/skeletons.dart';

const _amber = Color(0xFFF5A623);
const _blue = Color(0xFF0A84FF);
const _danger = Color(0xFFFF3B30);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _authService = AuthService();
  String _name = 'RideApp User';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
      return;
    }
    final user = await _authService.getUserProfile(uid);
    if (!mounted) return;
    setState(() {
      final name = user?['name'] as String?;
      if (name != null && name.isNotEmpty) _name = name;
      _isLoading = false;
    });
  }

  void _comingSoon(String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label coming soon')),
    );
  }

  Future<void> _logout() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = Theme.of(context).colorScheme.onSurface;
    final textSecondary = isDark
        ? Colors.white.withValues(alpha: 0.55)
        : const Color(0xFF0D0D1A).withValues(alpha: 0.55);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Theme.of(context).cardColor,
        title: Text('Logout', style: TextStyle(color: textPrimary)),
        content: Text(
          'Are you sure you want to logout?',
          style: TextStyle(color: textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout', style: TextStyle(color: _danger)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _authService.signOut();
    if (mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context) {
    final initial = _name.isEmpty ? 'U' : _name[0].toUpperCase();
    if (_isLoading) {
      return const Scaffold(
        body: SafeArea(child: ProfileScreenSkeleton()),
      );
    }
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ProfileHeader(name: _name, initial: initial),
              const SizedBox(height: 26),
              _QuickActionGrid(onTap: _comingSoon),
              const SizedBox(height: 20),
              const _SafetyCheckupCard(),
              const SizedBox(height: 18),
              _MenuList(onTap: _comingSoon),
              const SizedBox(height: 12),
              _MenuTile(
                icon: Icons.logout_rounded,
                title: 'Logout',
                iconColor: _danger,
                titleColor: _danger,
                onTap: _logout,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final String name;
  final String initial;

  const _ProfileHeader({required this.name, required this.initial});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = Theme.of(context).colorScheme.onSurface;
    final textSecondary = isDark
        ? Colors.white.withValues(alpha: 0.55)
        : const Color(0xFF0D0D1A).withValues(alpha: 0.55);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.star_rounded, color: _amber, size: 18),
                  const SizedBox(width: 5),
                  Text(
                    '5.0',
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        CircleAvatar(
          radius: 36,
          backgroundColor: Theme.of(context).cardColor,
          child: Text(
            initial,
            style: TextStyle(
              color: textPrimary,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickActionGrid extends StatelessWidget {
  final ValueChanged<String> onTap;

  const _QuickActionGrid({required this.onTap});

  @override
  Widget build(BuildContext context) {
    const actions = [
      (Icons.help_outline_rounded, 'Help', false),
      (Icons.account_balance_wallet_outlined, 'Wallet', false),
      (Icons.health_and_safety_outlined, 'Safety', false),
      (Icons.inbox_outlined, 'Inbox', true),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: actions.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 2.35,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
      ),
      itemBuilder: (_, index) {
        final action = actions[index];
        return _QuickActionCard(
          icon: action.$1,
          label: action.$2,
          showDot: action.$3,
          onTap: () => onTap(action.$2),
        );
      },
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool showDot;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.showDot,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary = Theme.of(context).colorScheme.onSurface;
    return Material(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(icon, color: textPrimary, size: 23),
                  if (showDot)
                    Positioned(
                      right: -3,
                      top: -3,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: _blue,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SafetyCheckupCard extends StatelessWidget {
  const _SafetyCheckupCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = Theme.of(context).colorScheme.onSurface;
    final textSecondary = isDark
        ? Colors.white.withValues(alpha: 0.55)
        : const Color(0xFF0D0D1A).withValues(alpha: 0.55);
    final divider = isDark
        ? Colors.white.withValues(alpha: 0.10)
        : const Color(0xFF0D0D1A).withValues(alpha: 0.10);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Safety checkup',
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  'Boost your safety by setting up more features',
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          SizedBox(
            width: 58,
            height: 58,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: 1 / 7,
                  strokeWidth: 5,
                  backgroundColor: divider,
                  color: _blue,
                  strokeCap: StrokeCap.round,
                ),
                Text(
                  '1/7',
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuList extends StatelessWidget {
  final ValueChanged<String> onTap;

  const _MenuList({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final divider = Theme.of(context).cardColor;
    const items = [
      (Icons.group_outlined, 'Family', 'Manage trusted contacts'),
      (Icons.settings_outlined, 'Settings', null),
      (Icons.bookmark_border_rounded, 'Saved Places', 'Home, work and more'),
      (Icons.help_outline_rounded, 'Help', null),
      (Icons.gavel_outlined, 'Legal', null),
    ];

    return Column(
      children: List.generate(items.length, (index) {
        final item = items[index];
        return Column(
          children: [
            _MenuTile(
              icon: item.$1,
              title: item.$2,
              subtitle: item.$3,
              onTap: () => onTap(item.$2),
            ),
            if (index < items.length - 1)
              Divider(height: 1, color: divider, indent: 54),
          ],
        );
      }),
    );
  }
}

class _MenuTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback onTap;
  final Color? iconColor;
  final Color? titleColor;

  const _MenuTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.iconColor,
    this.titleColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = Theme.of(context).colorScheme.onSurface;
    final textSecondary = isDark
        ? Colors.white.withValues(alpha: 0.55)
        : const Color(0xFF0D0D1A).withValues(alpha: 0.55);
    return Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        minLeadingWidth: 34,
        onTap: onTap,
        leading: Icon(icon, color: iconColor ?? textSecondary, size: 22),
        title: Text(
          title,
          style: TextStyle(
            color: titleColor ?? textPrimary,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle!,
                style: TextStyle(color: textSecondary, fontSize: 12),
              ),
        trailing:
            Icon(Icons.chevron_right_rounded, color: textSecondary, size: 22),
      ),
    );
  }
}
