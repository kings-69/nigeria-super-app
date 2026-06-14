import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/skeletons.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    final green = Theme.of(context).colorScheme.primary;

    return Scaffold(
      body: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Notifications',
                  style: GoogleFonts.plusJakartaSans(
                      color: text, fontSize: 28, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text('Driver updates and trip alerts',
                  style: GoogleFonts.plusJakartaSans(
                      color: glass.textSecondary, fontSize: 14)),
            ]),
          ),
          Expanded(
            child: uid == null
                ? _empty(glass)
                : StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('drivers')
                        .doc(uid)
                        .collection('notifications')
                        .orderBy('createdAt', descending: true)
                        .limit(50)
                        .snapshots(),
                    builder: (context, snap) {
                      if (snap.connectionState == ConnectionState.waiting) {
                        return const Center(
                            child: DriverSettingsScreenSkeleton());
                      }
                      final docs = snap.data?.docs ?? [];
                      if (docs.isEmpty) return _empty(glass);
                      return ListView.builder(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        itemCount: docs.length,
                        itemBuilder: (context, i) {
                          final d =
                              docs[i].data() as Map<String, dynamic>;
                          return _NotifCard(data: d);
                        },
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }

  Widget _empty(GlassTheme glass) => Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(Icons.notifications_none_rounded,
              size: 56, color: glass.textSecondary),
          const SizedBox(height: 12),
          Text('No notifications yet',
              style: GoogleFonts.plusJakartaSans(
                  color: glass.textSecondary, fontSize: 15)),
        ]),
      );
}

class _NotifCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _NotifCard({required this.data});

  IconData _icon(String? type) {
    switch (type) {
      case 'ride_request':
        return Icons.directions_car_rounded;
      case 'payment':
        return Icons.account_balance_wallet_rounded;
      case 'rating':
        return Icons.star_rounded;
      default:
        return Icons.notifications_rounded;
    }
  }

  String _timeAgo(dynamic ts) {
    if (ts == null) return '';
    DateTime dt;
    try {
      dt = (ts as Timestamp).toDate();
    } catch (_) {
      return '';
    }
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    final green = Theme.of(context).colorScheme.primary;
    final type = data['type'] as String?;
    final color =
        type == 'rating' ? AppTheme.amber : green;
    final isUnread = data['isRead'] == false;

    return GlassCard(
      margin: const EdgeInsets.only(bottom: 10),
      borderRadius: 16,
      padding: EdgeInsets.zero,
      child: Stack(children: [
        if (isUnread)
          Positioned(
              left: 0,
              top: 14,
              bottom: 14,
              child: Container(
                  width: 3,
                  decoration: BoxDecoration(
                      color: green,
                      borderRadius: BorderRadius.circular(2)))),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12)),
                child: Icon(_icon(type), color: color, size: 24)),
            const SizedBox(width: 12),
            Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                  Text(data['title'] ?? '',
                      style: GoogleFonts.plusJakartaSans(
                          color: text,
                          fontSize: 14,
                          fontWeight: isUnread
                              ? FontWeight.w800
                              : FontWeight.w600)),
                  const SizedBox(height: 3),
                  Text(data['body'] ?? '',
                      style: GoogleFonts.plusJakartaSans(
                          color: glass.textSecondary, fontSize: 12)),
                  const SizedBox(height: 5),
                  Text(_timeAgo(data['createdAt']),
                      style: GoogleFonts.plusJakartaSans(
                          color: glass.textSecondary, fontSize: 11)),
                ])),
            if (isUnread)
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
