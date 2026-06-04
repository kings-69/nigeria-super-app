import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    final items = [
      const _NotificationItem(
          Icons.directions_car_rounded,
          'Your driver has arrived',
          'CAR trip to Apo Abuja',
          '2 mins ago',
          true),
      const _NotificationItem(Icons.check_rounded, 'Trip completed',
          'You paid ₦1,550 for your trip', '1 hour ago', false),
      const _NotificationItem(
          Icons.account_balance_wallet_rounded,
          'Wallet credited',
          '₦500 bonus added to your wallet',
          'Yesterday',
          false),
      const _NotificationItem(Icons.notifications_rounded, 'Special offer',
          'Get 20% off your next 3 rides this weekend', '2 days ago', false),
      const _NotificationItem(Icons.verified_user_rounded, 'Account verified',
          'Your account is active and ready', '3 days ago', false),
    ];

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Notifications',
                  style: GoogleFonts.plusJakartaSans(
                      color: text, fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Text('Stay updated',
                  style: GoogleFonts.plusJakartaSans(
                      color: glass.textSecondary, fontSize: 14)),
              const SizedBox(height: 20),
              ...items.map((item) => _NotificationCard(item: item)),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final String time;
  final bool unread;

  const _NotificationItem(
      this.icon, this.title, this.subtitle, this.time, this.unread);
}

class _NotificationCard extends StatelessWidget {
  final _NotificationItem item;

  const _NotificationCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    final amber = Theme.of(context).colorScheme.primary;
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      borderRadius: 16,
      padding: EdgeInsets.zero,
      child: Stack(
        children: [
          if (item.unread)
            Positioned(
                left: 0,
                top: 14,
                bottom: 14,
                child: Container(
                    width: 3,
                    decoration: BoxDecoration(
                        color: amber, borderRadius: BorderRadius.circular(2)))),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                      color: amber.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12)),
                  child: Icon(item.icon, color: amber, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.title,
                          style: GoogleFonts.plusJakartaSans(
                              color: text,
                              fontSize: 14,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 3),
                      Text(item.subtitle,
                          style: GoogleFonts.plusJakartaSans(
                              color: glass.textSecondary, fontSize: 12)),
                      const SizedBox(height: 5),
                      Text(item.time,
                          style: GoogleFonts.plusJakartaSans(
                              color: glass.textSecondary, fontSize: 11)),
                    ],
                  ),
                ),
                if (item.unread)
                  Container(
                      width: 8,
                      height: 8,
                      decoration:
                          BoxDecoration(color: amber, shape: BoxShape.circle)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
