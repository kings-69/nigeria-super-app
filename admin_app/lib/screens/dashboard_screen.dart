import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared/shared.dart';
import '../services/admin_service.dart';
import '../theme/admin_theme.dart';
import '../widgets/skeletons.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  Map<String, dynamic> _stats = {};
  List<Map<String, dynamic>> _activity = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final stats = await AdminService.getDashboardStats();
      final actSnap = await FirebaseFirestore.instance
          .collection('rides')
          .orderBy('created_at', descending: true)
          .limit(10)
          .get();
      if (mounted) {
        setState(() {
          _stats = stats;
          _activity = actSnap.docs.map((d) => d.data()).toList();
          _loading = false;
        });
      }
    } catch (e, s) {
      await LoggerService.error('Dashboard', 'load_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'admin');
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: _loading
          ? const DashboardSkeleton()
          : RefreshIndicator(
              onRefresh: _load,
              color: kPrimary,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Dashboard',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    const Text('Overview of platform activity',
                        style: TextStyle(color: kTextSec, fontSize: 13)),
                    const SizedBox(height: 24),
                    // Stats grid
                    RepaintBoundary(
                        child: Wrap(
                      spacing: 16,
                      runSpacing: 16,
                      children: [
                        _StatCard(
                            'Rides Today',
                            '${_stats['rides_today'] ?? 0}',
                            Icons.directions_car,
                            kPrimary),
                        _StatCard(
                            'Rides This Week',
                            '${_stats['rides_week'] ?? 0}',
                            Icons.date_range_outlined,
                            kAccent),
                        _StatCard(
                            'Rides This Month',
                            '${_stats['rides_month'] ?? 0}',
                            Icons.calendar_month_outlined,
                            kOrange),
                        _StatCard(
                            'Revenue (Month)',
                            '₦${(_stats['revenue_month'] ?? 0.0).toStringAsFixed(0)}',
                            Icons.payments_outlined,
                            kAccent),
                        _StatCard(
                            'Commission (Month)',
                            '₦${(_stats['commission_month'] ?? 0.0).toStringAsFixed(0)}',
                            Icons.account_balance_outlined,
                            kPrimary),
                        _StatCard(
                            'Drivers Online',
                            '${_stats['drivers_online'] ?? 0}',
                            Icons.wifi,
                            const Color(0xFF4CAF50)),
                        _StatCard(
                            'Pending Approvals',
                            '${_stats['pending_approvals'] ?? 0}',
                            Icons.pending_actions,
                            kRed),
                      ],
                    )),
                    const SizedBox(height: 32),
                    const Text('Recent Activity',
                        style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    if (_activity.isEmpty)
                      const Text('No recent activity',
                          style: TextStyle(color: kTextSec))
                    else
                      ..._activity.map((r) => _ActivityTile(data: r)),
                  ],
                ),
              ),
            ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  const _StatCard(this.label, this.value, this.icon, this.color);

  @override
  Widget build(BuildContext context) => Container(
        width: 200,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: kBorder, width: 0.5),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Expanded(
                child: Text(label,
                    style: const TextStyle(color: kTextSec, fontSize: 12))),
          ]),
          const SizedBox(height: 10),
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 24, fontWeight: FontWeight.bold)),
        ]),
      );
}

class _ActivityTile extends StatelessWidget {
  final Map<String, dynamic> data;
  const _ActivityTile({required this.data});

  @override
  Widget build(BuildContext context) {
    final status = data['status'] as String? ?? 'requested';
    final pickup = (data['pickup_location'] as String? ?? '').split('|')[0];
    final dest = (data['destination'] as String? ?? '').split('|')[0];
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
          color: kCard,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: kBorder, width: 0.5)),
      child: Row(children: [
        Icon(Icons.directions_car, color: rideStatusColor(status), size: 16),
        const SizedBox(width: 10),
        Expanded(
            child: Text('$pickup → $dest',
                style: const TextStyle(color: Colors.white, fontSize: 13),
                maxLines: 1,
                overflow: TextOverflow.ellipsis)),
        const SizedBox(width: 8),
        statusBadge(status.toUpperCase(), rideStatusColor(status)),
      ]),
    );
  }
}
