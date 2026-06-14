import 'package:flutter/material.dart';
import '../../widgets/app_back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared/shared.dart';

class RatingsScreen extends StatefulWidget {
  const RatingsScreen({super.key});
  @override
  State<RatingsScreen> createState() => _RatingsScreenState();
}

class _RatingsScreenState extends State<RatingsScreen> {
  List<Map<String, dynamic>> _ratings = [];
  bool _loading = true;
  double _avg = 0;
  Map<int, int> _breakdown = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      setState(() => _loading = false);
      return;
    }
    try {
      final snap = await FirebaseFirestore.instance
          .collection('drivers')
          .doc(uid)
          .collection('ratings')
          .orderBy('created_at', descending: true)
          .limit(50)
          .get();
      final list = snap.docs.map((d) => d.data()).toList();
      final breakdown = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
      double total = 0;
      for (final r in list) {
        final stars = (r['stars'] ?? 5) as int;
        breakdown[stars] = (breakdown[stars] ?? 0) + 1;
        total += stars;
      }
      if (mounted) {
        setState(() {
          _ratings = list;
          _avg = list.isEmpty ? 0 : total / list.length;
          _breakdown = breakdown;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
          leading: const AppBackButton(), title: const Text('My Ratings')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: cs.card,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: cs.border, width: 0.5),
                          ),
                          child: Row(children: [
                            Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(_avg.toStringAsFixed(1),
                                      style: const TextStyle(
                                          fontSize: 48,
                                          fontWeight: FontWeight.bold)),
                                  Row(
                                      children: List.generate(
                                          5,
                                          (i) => Icon(
                                                i < _avg.round()
                                                    ? Icons.star
                                                    : Icons.star_border,
                                                color: cs.appOrange,
                                                size: 20,
                                              ))),
                                  const SizedBox(height: 4),
                                  Text('${_ratings.length} ratings',
                                      style: TextStyle(
                                          color: cs.textSecondary,
                                          fontSize: 12)),
                                ]),
                            const SizedBox(width: 24),
                            Expanded(
                              child: Column(
                                children: [5, 4, 3, 2, 1].map((star) {
                                  final count = _breakdown[star] ?? 0;
                                  final pct = _ratings.isEmpty
                                      ? 0.0
                                      : count / _ratings.length;
                                  return Padding(
                                    padding:
                                        const EdgeInsets.symmetric(vertical: 2),
                                    child: Row(children: [
                                      Text('$star',
                                          style: TextStyle(
                                              color: cs.textSecondary,
                                              fontSize: 11)),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(3),
                                          child: LinearProgressIndicator(
                                            value: pct,
                                            backgroundColor: cs.border,
                                            color: cs.appOrange,
                                            minHeight: 6,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Text('$count',
                                          style: TextStyle(
                                              color: cs.textSecondary,
                                              fontSize: 11)),
                                    ]),
                                  );
                                }).toList(),
                              ),
                            ),
                          ]),
                        ),
                        const SizedBox(height: 20),
                        if (_ratings.isNotEmpty) ...[
                          Align(
                            alignment: Alignment.centerLeft,
                            child: const Text('Recent Reviews',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w600)),
                          ),
                          const SizedBox(height: 12),
                          ..._ratings.take(20).map((r) => _ReviewTile(data: r)),
                        ],
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _ReviewTile extends StatelessWidget {
  final Map<String, dynamic> data;
  const _ReviewTile({required this.data});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final stars = (data['stars'] ?? 5) as int;
    final comment = data['comment'] as String? ?? '';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.border, width: 0.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          ...List.generate(
              5,
              (i) => Icon(
                    i < stars ? Icons.star : Icons.star_border,
                    color: cs.appOrange,
                    size: 16,
                  )),
          const Spacer(),
          Text(data['created_at']?.toString().substring(0, 10) ?? '',
              style: TextStyle(color: cs.textSecondary, fontSize: 11)),
        ]),
        if (comment.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(comment, style: const TextStyle(fontSize: 13)),
        ],
      ]),
    );
  }
}
