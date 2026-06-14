import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';

// ─── NOTIFICATIONS PANEL ──────────────────────────────────────
class NotificationsPanel extends StatelessWidget {
  const NotificationsPanel({super.key});

  static const _rideIcons = {
    'driver_accepted': Icons.check_circle_outline,
    'driver_arriving': Icons.directions_car,
    'driver_arrived': Icons.location_on,
    'trip_started': Icons.play_circle_outline,
    'trip_complete': Icons.flag_outlined,
  };

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final bg = Theme.of(context).colorScheme.surface;
    final primary = Theme.of(context).colorScheme.primary;
    final textSec = Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey;
    final divColor = Theme.of(context).dividerColor;

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: divColor, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Notifications',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                TextButton(
                  onPressed: uid == null
                      ? null
                      : () {
                          FirebaseFirestore.instance
                              .collection('notifications')
                              .where('user_id', isEqualTo: uid)
                              .where('is_read', isEqualTo: false)
                              .get()
                              .then((snap) {
                            final batch = FirebaseFirestore.instance.batch();
                            for (final d in snap.docs) {
                              batch.update(d.reference, {'is_read': true});
                            }
                            batch.commit();
                          });
                        },
                  child: Text('Mark all read',
                      style: TextStyle(color: primary, fontSize: 13)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (uid == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 32),
              child: Text('Sign in to see notifications'),
            )
          else
            StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('notifications')
                  .where('user_id', isEqualTo: uid)
                  .orderBy('created_at', descending: true)
                  .limit(20)
                  .snapshots(),
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 32),
                    child: CircularProgressIndicator(color: primary),
                  );
                }
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(children: [
                      Icon(Icons.notifications_none, color: textSec, size: 48),
                      const SizedBox(height: 12),
                      Text('No notifications',
                          style: TextStyle(color: textSec)),
                    ]),
                  );
                }
                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                  itemCount: docs.length,
                  separatorBuilder: (_, __) =>
                      Divider(height: 1, color: divColor),
                  itemBuilder: (_, i) {
                    final d = docs[i].data() as Map<String, dynamic>;
                    final type = d['type'] as String? ?? '';
                    final isRead = d['is_read'] as bool? ?? false;
                    final icon =
                        _rideIcons[type] ?? Icons.notifications_outlined;
                    final ts = d['created_at'];
                    final timeStr = ts != null
                        ? _timeAgo(
                            (ts as dynamic).toDate?.call() ?? DateTime.now())
                        : '';
                    return Material(
                      color: Colors.transparent,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(vertical: 4),
                        leading: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color:
                                primary.withValues(alpha: isRead ? 0.08 : 0.18),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(icon, color: primary, size: 20),
                        ),
                        title: Text(d['title'] ?? '',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight:
                                  isRead ? FontWeight.normal : FontWeight.w600,
                              color: Theme.of(context).colorScheme.onSurface,
                            )),
                        subtitle: Text(d['message'] ?? '',
                            style: TextStyle(color: textSec, fontSize: 12)),
                        trailing: Text(timeStr,
                            style: TextStyle(color: textSec, fontSize: 11)),
                        onTap: () {
                          if (!isRead) {
                            docs[i].reference.update({'is_read': true});
                          }
                        },
                      ),
                    );
                  },
                );
              },
            ),
        ],
      ),
    );
  }

  String _timeAgo(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }
}

// ─── BUSINESS DELIVERY SCREEN ────────────────────────────────
class _BusinessDeliveryScreen extends StatelessWidget {
  final String title;
  const _BusinessDeliveryScreen({required this.title});

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    final bg = Theme.of(context).scaffoldBackgroundColor;
    return Scaffold(
      backgroundColor: bg,
      body: Stack(
        children: [
          Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 28),
                  Icon(Icons.business_center_outlined, size: 72, color: primary),
                  const SizedBox(height: 24),
                  Text('Business Delivery',
                      style: Theme.of(context)
                          .textTheme
                          .headlineSmall
                          ?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  Text(
                    'Available for registered business accounts only.\nIndividual customers cannot place delivery orders.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .bodyMedium
                        ?.copyWith(height: 1.6),
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text(
                              'Business registration coming soon. Stay tuned!')),
                    ),
                    icon: const Icon(Icons.store_outlined),
                    label: const Text('Register Your Business'),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            top: 48,
            left: 16,
            child: SafeArea(
              child: CircleAvatar(
                backgroundColor: Colors.white12,
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  onPressed: () => Navigator.canPop(context)
                      ? Navigator.pop(context)
                      : context.go('/home'),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FoodScreen extends StatelessWidget {
  const FoodScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const _BusinessDeliveryScreen(title: 'Food Delivery');
}

class PackageScreen extends StatelessWidget {
  const PackageScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const _BusinessDeliveryScreen(title: 'Package Delivery');
}

class GroceryScreen extends StatelessWidget {
  const GroceryScreen({super.key});
  @override
  Widget build(BuildContext context) =>
      const _BusinessDeliveryScreen(title: 'Grocery Delivery');
}
