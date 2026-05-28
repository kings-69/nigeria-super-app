import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../services/auth_service.dart';

const _bg = Color(0xFF0D0D1A);
const _card = Color(0xFF1A1A2E);
const _primary = Color(0xFF6C63FF);
const _accent = Color(0xFF3ECF8E);
const _border = Color(0xFF2D2D3D);

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _authService = AuthService();

  // Shown until real user data loads from Firestore
  String _name = 'Kings';
  String _phone = '+234 000 000 0000';
  String _email = '';

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final uid = _authService.currentUser?.uid;
    if (uid == null) return;
    final user = await _authService.getUserProfile(uid);
    if (user != null && mounted) {
      setState(() {
        _name = user.name.isNotEmpty ? user.name : _name;
        _phone = user.phone.isNotEmpty ? user.phone : _phone;
        _email = user.email;
      });
    }
  }

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: _card,
        title: const Text('Logout', style: TextStyle(color: Colors.white)),
        content: const Text('Are you sure you want to logout?',
            style: TextStyle(color: Color(0xFF888888))),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child:
                const Text('Logout', style: TextStyle(color: Colors.redAccent)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _authService.signOut();
      if (mounted) context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final initials = _name.isNotEmpty ? _name[0].toUpperCase() : 'U';
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        title: const Text('Profile',
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        backgroundColor: _bg,
        elevation: 0,
        automaticallyImplyLeading: false,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            // Avatar + info
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _border, width: 0.5),
              ),
              child: Column(
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [_primary, _accent],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Center(
                      child: Text(initials,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 28,
                              fontWeight: FontWeight.bold)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(_name,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(_phone,
                      style: const TextStyle(
                          color: Color(0xFF888888), fontSize: 13)),
                  if (_email.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(_email,
                        style: const TextStyle(
                            color: Color(0xFF888888), fontSize: 13)),
                  ],
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Edit profile coming soon')),
                    ),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 8),
                      decoration: BoxDecoration(
                        color: _primary.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                        border:
                            Border.all(color: _primary.withValues(alpha: 0.3)),
                      ),
                      child: const Text('Edit Profile',
                          style: TextStyle(
                              color: _primary,
                              fontSize: 13,
                              fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Menu items
            _buildMenuSection([
              _MenuItem(
                  icon: Icons.description_outlined,
                  label: 'My Documents',
                  onTap: () {}),
              _MenuItem(
                  icon: Icons.credit_card_outlined,
                  label: 'Payment Methods',
                  onTap: () {}),
              _MenuItem(
                  icon: Icons.notifications_outlined,
                  label: 'Notification Settings',
                  onTap: () {}),
            ]),
            const SizedBox(height: 12),
            _buildMenuSection([
              _MenuItem(
                  icon: Icons.help_outline,
                  label: 'Help & Support',
                  onTap: () {}),
              _MenuItem(
                  icon: Icons.privacy_tip_outlined,
                  label: 'Privacy Policy',
                  onTap: () {}),
            ]),
            const SizedBox(height: 12),
            _buildMenuSection([
              _MenuItem(
                icon: Icons.logout,
                label: 'Logout',
                onTap: _logout,
                color: Colors.redAccent,
              ),
            ]),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuSection(List<_MenuItem> items) {
    return Container(
      decoration: BoxDecoration(
        color: _card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _border, width: 0.5),
      ),
      child: Column(
        children: items.asMap().entries.map((e) {
          final isLast = e.key == items.length - 1;
          return Column(
            children: [
              ListTile(
                onTap: e.value.onTap,
                leading: Icon(e.value.icon,
                    color: e.value.color ?? const Color(0xFF888888), size: 20),
                title: Text(e.value.label,
                    style: TextStyle(
                        color: e.value.color ?? Colors.white, fontSize: 14)),
                trailing: e.value.color == null
                    ? const Icon(Icons.chevron_right,
                        color: Color(0xFF555555), size: 18)
                    : null,
              ),
              if (!isLast)
                const Divider(height: 0, color: Color(0xFF222233), indent: 52),
            ],
          );
        }).toList(),
      ),
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color? color;
  const _MenuItem(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.color});
}
