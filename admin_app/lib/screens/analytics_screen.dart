import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared/shared.dart';
import '../theme/admin_theme.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _rides = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final snap = await FirebaseFirestore.instance
          .collection('rides')
          .where('created_at',
              isGreaterThanOrEqualTo: DateTime.now()
                  .subtract(const Duration(days: 30))
                  .toIso8601String())
          .get();
      if (mounted) {
        setState(() {
          _rides = snap.docs.map((d) => d.data()).toList();
          _loading = false;
        });
      }
    } catch (e, s) {
      await LoggerService.error('Analytics', 'load_failed',
          errorMessage: e.toString(), stackTrace: s, appName: 'admin');
      if (mounted) setState(() => _loading = false);
    }
  }

  List<BarChartGroupData> _dailyBars() {
    final now = DateTime.now();
    return List.generate(7, (i) {
      final day = now.subtract(Duration(days: 6 - i));
      final count = _rides.where((r) {
        final dt = DateTime.tryParse(r['created_at'] ?? '');
        return dt != null &&
            dt.year == day.year &&
            dt.month == day.month &&
            dt.day == day.day;
      }).length;
      return BarChartGroupData(x: i, barRods: [
        BarChartRodData(
            toY: count.toDouble(),
            color: kPrimary,
            width: 20,
            borderRadius: BorderRadius.circular(4)),
      ]);
    });
  }

  List<BarChartGroupData> _weeklyRevenueBars() {
    final now = DateTime.now();
    return List.generate(4, (i) {
      final weekStart = now.subtract(Duration(days: (3 - i) * 7 + 7));
      final weekEnd = now.subtract(Duration(days: (3 - i) * 7));
      final revenue = _rides.where((r) {
        final dt = DateTime.tryParse(r['created_at'] ?? '');
        return dt != null &&
            dt.isAfter(weekStart) &&
            dt.isBefore(weekEnd) &&
            r['status'] == 'completed';
      }).fold(
          0.0, (acc, r) => acc + ((r['fare'] ?? 0) as num).toDouble() * 0.15);
      return BarChartGroupData(x: i, barRods: [
        BarChartRodData(
            toY: revenue,
            color: kAccent,
            width: 30,
            borderRadius: BorderRadius.circular(4)),
      ]);
    });
  }

  Map<String, int> _topCities() {
    final counts = <String, int>{};
    for (final r in _rides) {
      final pickup = (r['pickup_location'] as String? ?? '').split('|')[0];
      if (pickup.isNotEmpty) counts[pickup] = (counts[pickup] ?? 0) + 1;
    }
    final sorted = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return Map.fromEntries(sorted.take(5));
  }

  List<BarChartGroupData> _peakHourBars() {
    final hourCounts = List.filled(24, 0);
    for (final r in _rides) {
      final dt = DateTime.tryParse(r['created_at'] ?? '');
      if (dt != null) hourCounts[dt.hour]++;
    }
    return List.generate(
        24,
        (i) => BarChartGroupData(x: i, barRods: [
              BarChartRodData(
                  toY: hourCounts[i].toDouble(),
                  color: kOrange,
                  width: 8,
                  borderRadius: BorderRadius.circular(2)),
            ]));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: kBg,
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Analytics',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('${_rides.length} rides in last 30 days',
                      style: const TextStyle(color: kTextSec, fontSize: 13)),
                  const SizedBox(height: 24),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                        child: _ChartCard(
                      title: 'Rides Per Day (Last 7 Days)',
                      child: BarChart(BarChartData(
                        barGroups: _dailyBars(),
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          leftTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, _) {
                              final days = [
                                'Mon',
                                'Tue',
                                'Wed',
                                'Thu',
                                'Fri',
                                'Sat',
                                'Sun'
                              ];
                              final idx = v.toInt();
                              return Text(idx < days.length ? days[idx] : '',
                                  style: const TextStyle(
                                      color: kTextSec, fontSize: 10));
                            },
                          )),
                        ),
                        barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (g, gi, rod, ri) => BarTooltipItem(
                              '${rod.toY.toInt()} rides',
                              const TextStyle(
                                  color: Colors.white, fontSize: 11)),
                        )),
                      )),
                    )),
                    const SizedBox(width: 16),
                    Expanded(
                        child: _ChartCard(
                      title: 'Commission Revenue (Last 4 Weeks)',
                      child: BarChart(BarChartData(
                        barGroups: _weeklyRevenueBars(),
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          leftTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, _) => Text('W${v.toInt() + 1}',
                                style: const TextStyle(
                                    color: kTextSec, fontSize: 10)),
                          )),
                        ),
                        barTouchData: BarTouchData(
                            touchTooltipData: BarTouchTooltipData(
                          getTooltipItem: (g, gi, rod, ri) => BarTooltipItem(
                              '₦${rod.toY.toStringAsFixed(0)}',
                              const TextStyle(
                                  color: Colors.white, fontSize: 11)),
                        )),
                      )),
                    )),
                  ]),
                  const SizedBox(height: 16),
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(
                        child: _ChartCard(
                      title: 'Peak Hours',
                      child: BarChart(BarChartData(
                        barGroups: _peakHourBars(),
                        gridData: const FlGridData(show: false),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          leftTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          rightTitles: const AxisTitles(
                              sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                              sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (v, _) {
                              final h = v.toInt();
                              if (h % 6 != 0) return const SizedBox.shrink();
                              return Text('${h}h',
                                  style: const TextStyle(
                                      color: kTextSec, fontSize: 9));
                            },
                          )),
                        ),
                      )),
                    )),
                    const SizedBox(width: 16),
                    Expanded(
                        child: _ChartCard(
                      title: 'Top 5 Pickup Locations',
                      child: _topCities().isEmpty
                          ? const Center(
                              child: Text('No data',
                                  style: TextStyle(color: kTextSec)))
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: _topCities()
                                  .entries
                                  .map((e) => Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 4),
                                        child: Row(children: [
                                          Expanded(
                                              child: Text(e.key,
                                                  style: const TextStyle(
                                                      color: Colors.white,
                                                      fontSize: 12),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis)),
                                          const SizedBox(width: 8),
                                          Text('${e.value}',
                                              style: const TextStyle(
                                                  color: kPrimary,
                                                  fontWeight: FontWeight.bold)),
                                        ]),
                                      ))
                                  .toList(),
                            ),
                    )),
                  ]),
                ],
              ),
            ),
    );
  }
}

class _ChartCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _ChartCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) => Container(
        height: 240,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
            color: kCard,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: kBorder, width: 0.5)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Expanded(child: child),
        ]),
      );
}
