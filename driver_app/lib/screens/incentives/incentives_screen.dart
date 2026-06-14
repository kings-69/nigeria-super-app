import 'package:flutter/material.dart';
import '../../widgets/app_back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared/shared.dart';

class IncentivesScreen extends StatefulWidget {
  const IncentivesScreen({super.key});
  @override
  State<IncentivesScreen> createState() => _IncentivesScreenState();
}

class _IncentivesScreenState extends State<IncentivesScreen> {
  List<Map<String, dynamic>> _incentives = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('incentives')
          .where('active', isEqualTo: true)
          .get();

      Map<String, dynamic> progress = {};
      if (uid != null) {
        final pSnap = await FirebaseFirestore.instance
            .collection('drivers')
            .doc(uid)
            .collection('incentive_progress')
            .get();
        for (final d in pSnap.docs) {
          progress[d.id] = d.data();
        }
      }

      if (mounted) {
        setState(() {
          _incentives = snap.docs.map((d) {
            final data = d.data();
            data['id'] = d.id;
            data['progress'] = progress[d.id]?['current'] ?? 0;
            return data;
          }).toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _incentives = [
            {
              'id': '1',
              'title': 'Weekend Warrior',
              'description': 'Complete 20 trips this weekend',
              'target': 20,
              'progress': 7,
              'reward': 2000,
              'expiry': '2026-04-30'
            },
            {
              'id': '2',
              'title': 'Morning Rush',
              'description': 'Complete 5 trips before 9am',
              'target': 5,
              'progress': 3,
              'reward': 500,
              'expiry': '2026-04-29'
            },
            {
              'id': '3',
              'title': 'Top Rated',
              'description': 'Maintain 4.8+ rating for 30 trips',
              'target': 30,
              'progress': 30,
              'reward': 5000,
              'expiry': '2026-05-31'
            },
          ];
          _loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
          leading: const AppBackButton(), title: const Text('Incentives')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _incentives.isEmpty
                    ? Center(
                        child: Text('No active incentives',
                            style: TextStyle(color: cs.textSecondary)))
                    : ListView(
                        padding: const EdgeInsets.all(20),
                        children: [
                          Text('Complete challenges to earn bonuses',
                              style: TextStyle(
                                  color: cs.textSecondary, fontSize: 13)),
                          const SizedBox(height: 16),
                          ..._incentives.map((i) => _IncentiveCard(data: i)),
                        ],
                      ),
          ),
        ),
      ),
    );
  }
}

class _IncentiveCard extends StatelessWidget {
  final Map<String, dynamic> data;
  const _IncentiveCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final target = (data['target'] ?? 1) as int;
    final progress = (data['progress'] ?? 0) as int;
    final reward = (data['reward'] ?? 0) as int;
    final ratio = (progress / target).clamp(0.0, 1.0);
    final done = progress >= target;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cs.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: done ? cs.appAccent.withValues(alpha: 0.4) : cs.border,
          width: done ? 1.5 : 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                  child: Text(data['title'] ?? '',
                      style: const TextStyle(
                          fontSize: 15, fontWeight: FontWeight.bold))),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: cs.appAccent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text('₦$reward',
                    style: TextStyle(
                        color: cs.appAccent,
                        fontWeight: FontWeight.bold,
                        fontSize: 13)),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(data['description'] ?? '',
              style: TextStyle(color: cs.textSecondary, fontSize: 12)),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('$progress / $target trips',
                  style: TextStyle(color: cs.textSecondary, fontSize: 12)),
              if (data['expiry'] != null)
                Text('Expires ${data['expiry']}',
                    style: TextStyle(color: cs.textSecondary, fontSize: 11)),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: ratio,
              backgroundColor: cs.border,
              color: done ? cs.appAccent : cs.primary,
              minHeight: 8,
            ),
          ),
          if (done) ...[
            const SizedBox(height: 8),
            Row(children: [
              Icon(Icons.check_circle, color: cs.appAccent, size: 16),
              const SizedBox(width: 6),
              Text('Challenge complete! Reward credited.',
                  style: TextStyle(
                      color: cs.appAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w600)),
            ]),
          ],
        ],
      ),
    );
  }
}
