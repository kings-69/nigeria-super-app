import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';
import '../../services/driver_ride_service.dart';

// TODO(payout): Wire Withdraw button here once the Paystack Transfer API
// backend endpoint (POST /api/payout) is implemented server-side.

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});
  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabs;
  final _rideService = DriverRideService();
  List<RideModel> _rides = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rides = await _rideService.getCompletedRides();
      if (mounted) {
        setState(() {
          _rides = rides;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  double _earningsFor(DateTime from) {
    final cut = 1 - AppConstants.commissionPercent;
    return _rides
        .where((r) => r.createdAt.isAfter(from))
        .fold(0.0, (acc, r) => acc + r.fare * cut);
  }

  List<BarChartGroupData> _buildBars(List<RideModel> rides, int days) {
    final cut = 1 - AppConstants.commissionPercent;
    final now = DateTime.now();
    return List.generate(days, (i) {
      final day = now.subtract(Duration(days: days - 1 - i));
      final total = rides
          .where((r) =>
              r.createdAt.year == day.year &&
              r.createdAt.month == day.month &&
              r.createdAt.day == day.day)
          .fold(0.0, (acc, r) => acc + r.fare * cut);
      return BarChartGroupData(x: i, barRods: [
        BarChartRodData(
          toY: total,
          color: AppTheme.primary,
          width: days <= 7 ? 16 : 8,
          borderRadius: BorderRadius.circular(4),
        ),
      ]);
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final todayEarnings = _earningsFor(DateTime(now.year, now.month, now.day));
    final weekEarnings = _earningsFor(now.subtract(const Duration(days: 7)));
    final monthEarnings = _earningsFor(DateTime(now.year, now.month, 1));
    final avgFare = _rides.isEmpty
        ? 0.0
        : _rides.fold(0.0, (acc, r) => acc + r.fare) / _rides.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Earnings'),
        automaticallyImplyLeading: false,
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/wallet'),
            icon: Icon(Icons.account_balance_wallet_outlined,
                color: Theme.of(context).colorScheme.appAccent, size: 18),
            label: Text('Wallet',
                style:
                    TextStyle(color: Theme.of(context).colorScheme.appAccent)),
          ),
        ],
        bottom: TabBar(
          controller: _tabs,
          indicatorColor: cs.primary,
          labelColor: cs.primary,
          unselectedLabelColor: cs.textSecondary,
          tabs: const [
            Tab(text: 'Daily'),
            Tab(text: 'Weekly'),
            Tab(text: 'Monthly')
          ],
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                        child: Row(children: [
                          Expanded(
                              child: _EarningsCard(
                                  label: 'Today',
                                  amount: todayEarnings,
                                  color: cs.primary)),
                          const SizedBox(width: 8),
                          Expanded(
                              child: _EarningsCard(
                                  label: 'This Week',
                                  amount: weekEarnings,
                                  color: cs.appAccent)),
                          const SizedBox(width: 8),
                          Expanded(
                              child: _EarningsCard(
                                  label: 'This Month',
                                  amount: monthEarnings,
                                  color: cs.appOrange)),
                        ]),
                      ),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: cs.card,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: cs.border, width: 0.5),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Avg fare: ₦${avgFare.toStringAsFixed(0)}',
                                  style: TextStyle(
                                      color: cs.textSecondary, fontSize: 12)),
                              Text('${_rides.length} total trips',
                                  style: TextStyle(
                                      color: cs.textSecondary, fontSize: 12)),
                            ],
                          ),
                        ),
                      ),
                      Expanded(
                        child: TabBarView(
                          controller: _tabs,
                          children: [
                            _ChartView(
                                bars: _buildBars(_rides, 7),
                                label: 'Last 7 days'),
                            _ChartView(
                                bars: _buildBars(_rides, 14),
                                label: 'Last 14 days'),
                            _ChartView(
                                bars: _buildBars(_rides, 30),
                                label: 'Last 30 days'),
                          ],
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _ChartView extends StatelessWidget {
  final List<BarChartGroupData> bars;
  final String label;
  const _ChartView({required this.bars, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasData = bars.any((b) => b.barRods.first.toY > 0);
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: cs.textSecondary, fontSize: 12)),
          const SizedBox(height: 12),
          Expanded(
            child: hasData
                ? BarChart(BarChartData(
                    barGroups: bars,
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: const FlTitlesData(
                      leftTitles:
                          AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      topTitles:
                          AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      rightTitles:
                          AxisTitles(sideTitles: SideTitles(showTitles: false)),
                      bottomTitles:
                          AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    ),
                    barTouchData: BarTouchData(
                      touchTooltipData: BarTouchTooltipData(
                        getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                            BarTooltipItem(
                                '₦${rod.toY.toStringAsFixed(0)}',
                                const TextStyle(
                                    color: Colors.white, fontSize: 12)),
                      ),
                    ),
                  ))
                : Center(
                    child: Text('No trips yet',
                        style: TextStyle(color: cs.textSecondary))),
          ),
        ],
      ),
    );
  }
}

class _EarningsCard extends StatelessWidget {
  final String label;
  final double amount;
  final Color color;
  const _EarningsCard(
      {required this.label, required this.amount, required this.color});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withValues(alpha: 0.3), width: 0.5),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label,
              style: TextStyle(
                  color: Theme.of(context).colorScheme.textSecondary,
                  fontSize: 10)),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('₦${amount.toStringAsFixed(0)}',
                style: TextStyle(
                    color: color, fontSize: 15, fontWeight: FontWeight.bold)),
          ),
        ]),
      );
}
