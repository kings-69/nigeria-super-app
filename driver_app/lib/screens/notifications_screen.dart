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
      const _Item(Icons.directions_car_rounded, 'New trip request',
          'CAR • Abuja Gwarinpa → Apo Abuja • ₦1,550', 'Just now', true),
      const _Item(Icons.check_rounded, 'Trip completed',
          'You earned ₦1,317 (after commission)', '2 hours ago', false),
      const _Item(Icons.account_balance_wallet_rounded, 'Withdrawal processed',
          '₦5,000 sent to your bank account', 'Yesterday', false),
      const _Item(Icons.star_rounded, 'New rating received',
          'A customer rated you 5 stars!', '2 days ago', false),
      const _Item(Icons.notifications_rounded, 'Peak hours alert',
          'High demand in Wuse 2 right now. Go online!', '3 days ago', false),
    ];
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Notifications',
                style: GoogleFonts.plusJakartaSans(
                    color: text, fontSize: 28, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text('Driver updates and trip alerts',
                style: GoogleFonts.plusJakartaSans(
                    color: glass.textSecondary, fontSize: 14)),
            const SizedBox(height: 20),
            ...items.map((item) => _NotificationCard(item: item)),
          ]),
        ),
      ),
    );
  }
}

class _Item {
  final IconData icon;
  final String title;
  final String subtitle;
  final String time;
  final bool unread;
  const _Item(this.icon, this.title, this.subtitle, this.time, this.unread);
}

class _NotificationCard extends StatelessWidget {
  final _Item item;
  const _NotificationCard({required this.item});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    final green = Theme.of(context).colorScheme.primary;
    final color = item.icon == Icons.star_rounded ? AppTheme.amber : green;
    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      borderRadius: 16,
      padding: EdgeInsets.zero,
      child: Stack(children: [
        if (item.unread)
          Positioned(
              left: 0,
              top: 14,
              bottom: 14,
              child: Container(
                  width: 3,
                  decoration: BoxDecoration(
                      color: green, borderRadius: BorderRadius.circular(2)))),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(item.icon, color: color, size: 24)),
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
                ])),
            if (item.unread)
              Container(
                  width: 8,
                  height: 8,
                  decoration:
                      BoxDecoration(color: green, shape: BoxShape.circle)),
          ]),
        ),
      ]),
    );
  }
}
