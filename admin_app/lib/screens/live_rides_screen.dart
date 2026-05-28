import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../theme/admin_theme.dart';

class LiveRidesScreen extends StatelessWidget {
  const LiveRidesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Live Rides',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            const Text('All active and recent rides',
                style: TextStyle(color: kTextSec, fontSize: 13)),
            const SizedBox(height: 16),
            // Map placeholder
            Container(
              height: 180,
              decoration: BoxDecoration(
                color: kCard,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kBorder, width: 0.5),
              ),
              child: const Center(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.map_outlined, color: kPrimary, size: 40),
                      SizedBox(height: 8),
                      Text('Live map — add Google Maps API key to enable',
                          style: TextStyle(color: kTextSec, fontSize: 12)),
                    ]),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('rides')
                    .where('status',
                        whereIn: ['requested', 'accepted', 'ongoing'])
                    .orderBy('created_at', descending: true)
                    .snapshots(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(color: kPrimary));
                  }
                  final docs = snap.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return const Center(
                        child: Text('No active rides right now',
                            style: TextStyle(color: kTextSec)));
                  }
                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (_, i) {
                      final d = docs[i].data() as Map<String, dynamic>;
                      return _RideTile(data: d);
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RideTile extends StatelessWidget {
  final Map<String, dynamic> data;
  const _RideTile({required this.data});

  @override
  Widget build(BuildContext context) {
    final status = data['status'] as String? ?? 'requested';
    final pickup = (data['pickup_location'] as String? ?? '').split('|')[0];
    final dest = (data['destination'] as String? ?? '').split('|')[0];
    final fare = (data['fare'] ?? 0).toDouble();
    final rideType = data['ride_type'] as String? ?? 'car';
    final icon = rideType == 'car'
        ? '🚗'
        : rideType == 'bike'
            ? '🏍'
            : '🛺';

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kBorder, width: 0.5)),
      child: Row(children: [
        Text(icon, style: const TextStyle(fontSize: 20)),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$pickup → $dest',
              style: const TextStyle(color: Colors.white, fontSize: 13),
              maxLines: 1,
              overflow: TextOverflow.ellipsis),
          Text('₦${fare.toStringAsFixed(0)}  •  ${data['user_id'] ?? ''}',
              style: const TextStyle(color: kTextSec, fontSize: 11)),
        ])),
        statusBadge(status.toUpperCase(), rideStatusColor(status)),
      ]),
    );
  }
}
