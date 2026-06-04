import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/auth_service.dart';

const _bg = Color(0xFF000000);
const _surface = Color(0xFF1C1C1C);
const _surface2 = Color(0xFF2C2C2C);
const _amber = Color(0xFFF5A623);
const _textPrimary = Color(0xFFFFFFFF);
const _textSecondary = Color(0xFFAAAAAA);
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

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) return;
    final user = await _authService.getUserProfile(uid);
    if (user != null && mounted && user.name.isNotEmpty) {
      setState(() => _name = user.name);
    }
  }

  void _comingSoon(String label) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('$label coming soon')),
    );
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _surface,
        title: const Text('Logout', style: TextStyle(color: _textPrimary)),
        content: const Text(
          'Are you sure you want to logout?',
          style: TextStyle(color: _textSecondary),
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
    return Scaffold(
      backgroundColor: _bg,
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
                style: const TextStyle(
                  color: _textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Row(
                children: [
                  Icon(Icons.star_rounded, color: _amber, size: 18),
                  SizedBox(width: 5),
                  Text(
                    '5.0',
                    style: TextStyle(
                      color: _textSecondary,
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
          backgroundColor: _surface2,
          child: Text(
            initial,
            style: const TextStyle(
              color: _textPrimary,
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
    return Material(
      color: _surface,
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
                  Icon(icon, color: _textPrimary, size: 23),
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
                  style: const TextStyle(
                    color: _textPrimary,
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
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Safety checkup',
                  style: TextStyle(
                    color: _textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Boost your safety by setting up more features',
                  style: TextStyle(
                    color: _textSecondary,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(width: 16),
          SizedBox(
            width: 58,
            height: 58,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  value: 1 / 7,
                  strokeWidth: 5,
                  backgroundColor: _surface2,
                  color: _blue,
                  strokeCap: StrokeCap.round,
                ),
                Text(
                  '1/7',
                  style: TextStyle(
                    color: _textPrimary,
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
              const Divider(height: 1, color: _surface, indent: 54),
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
  final Color iconColor;
  final Color titleColor;

  const _MenuTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.iconColor = _textSecondary,
    this.titleColor = _textPrimary,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        minLeadingWidth: 34,
        onTap: onTap,
        leading: Icon(icon, color: iconColor, size: 22),
        title: Text(
          title,
          style: TextStyle(
            color: titleColor,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: subtitle == null
            ? null
            : Text(
                subtitle!,
                style: const TextStyle(color: _textSecondary, fontSize: 12),
              ),
        trailing: const Icon(Icons.chevron_right_rounded,
            color: _textSecondary, size: 22),
      ),
    );
  }
}
