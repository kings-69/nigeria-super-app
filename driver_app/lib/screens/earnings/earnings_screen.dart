import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared/shared.dart';
import '../../services/driver_ride_service.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});
  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen>
    with SingleTickerProviderStateMixin {
  static const _minWithdrawal = 1000.0;

  late final TabController _tabs;
  final _rideService = DriverRideService();
  List<RideModel> _rides = [];
  double _walletBalance = 0;
  double _cashEarnings = 0;
  double _cardEarnings = 0;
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
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final results = await Future.wait([
        _rideService.getCompletedRides(),
        FirebaseFirestore.instance.collection('drivers').doc(uid).get(),
      ]);
      final rides = results[0] as List<RideModel>;
      final driver = results[1] as DocumentSnapshot<Map<String, dynamic>>;
      final wallet = driver.data()?['wallet'] as Map<String, dynamic>? ?? {};
      if (!mounted) return;
      setState(() {
        _rides = rides;
        _walletBalance = _amount(wallet['balance']);
        _cashEarnings = _amount(wallet['cash_earnings']);
        _cardEarnings = _amount(wallet['card_earnings']);
        _loading = false;
      });
    } catch (e, s) {
      // ignore: avoid_print
      print('EarningsScreen load_earnings_failed: $e');
      await LoggerService.error('EarningsScreen', 'load_earnings_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s);
      if (!mounted) return;
      setState(() {
        _rides = [];
        _walletBalance = 0;
        _cashEarnings = 0;
        _cardEarnings = 0;
        _loading = false;
      });
    }
  }

  static double _amount(dynamic value) => value is num ? value.toDouble() : 0;

  double _earningsFor(DateTime from) {
    final cut = 1 - AppConstants.commissionPercent;
    return _rides
        .where((ride) => ride.createdAt.isAfter(from))
        .fold(0, (total, ride) => total + ride.fare * cut);
  }

  List<BarChartGroupData> _buildBars(int days) {
    final cut = 1 - AppConstants.commissionPercent;
    final now = DateTime.now();
    return List.generate(days, (index) {
      final day = now.subtract(Duration(days: days - 1 - index));
      final total = _rides
          .where((ride) =>
              ride.createdAt.year == day.year &&
              ride.createdAt.month == day.month &&
              ride.createdAt.day == day.day)
          .fold(0.0, (total, ride) => total + ride.fare * cut);
      return BarChartGroupData(x: index, barRods: [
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
    final avgFare = _rides.isEmpty
        ? 0.0
        : _rides.fold(0.0, (total, ride) => total + ride.fare) / _rides.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Earnings'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    color: AppTheme.primary,
                    onRefresh: _load,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _WalletCard(
                            balance: _walletBalance,
                            cashEarnings: _cashEarnings,
                            cardEarnings: _cardEarnings,
                            canWithdraw: _walletBalance >= _minWithdrawal,
                            onWithdraw: () => context.push('/wallet'),
                          ),
                          const SizedBox(height: 20),
                          Container(
                            decoration: BoxDecoration(
                              color: cs.card,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: TabBar(
                              controller: _tabs,
                              indicatorColor: cs.primary,
                              labelColor: cs.primary,
                              unselectedLabelColor: cs.textSecondary,
                              tabs: const [
                                Tab(text: 'Daily'),
                                Tab(text: 'Weekly'),
                                Tab(text: 'Monthly'),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(children: [
                            Expanded(
                              child: _EarningsCard(
                                label: 'Today',
                                amount: _earningsFor(
                                    DateTime(now.year, now.month, now.day)),
                                color: cs.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _EarningsCard(
                                label: 'This Week',
                                amount: _earningsFor(
                                    now.subtract(const Duration(days: 7))),
                                color: cs.appAccent,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: _EarningsCard(
                                label: 'This Month',
                                amount: _earningsFor(
                                    DateTime(now.year, now.month, 1)),
                                color: cs.appOrange,
                              ),
                            ),
                          ]),
                          const SizedBox(height: 8),
                          _FareStats(
                              avgFare: avgFare, totalTrips: _rides.length),
                          SizedBox(
                            height: 230,
                            child: TabBarView(
                              controller: _tabs,
                              children: [
                                _ChartView(
                                    bars: _buildBars(7), label: 'Last 7 days'),
                                _ChartView(
                                    bars: _buildBars(14),
                                    label: 'Last 14 days'),
                                _ChartView(
                                    bars: _buildBars(30),
                                    label: 'Last 30 days'),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text('Recent Transactions',
                              style: TextStyle(
                                  fontSize: 16, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 12),
                          const _TransactionHistory(),
                        ],
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _WalletCard extends StatelessWidget {
  final double balance;
  final double cashEarnings;
  final double cardEarnings;
  final bool canWithdraw;
  final VoidCallback onWithdraw;

  const _WalletCard({
    required this.balance,
    required this.cashEarnings,
    required this.cardEarnings,
    required this.canWithdraw,
    required this.onWithdraw,
  });

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.primary, Color(0xFF4B438F)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Row(children: [
            Icon(Icons.account_balance_wallet_outlined,
                color: Colors.white, size: 18),
            SizedBox(width: 8),
            Text('Wallet',
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600)),
          ]),
          const SizedBox(height: 14),
          Text('₦${balance.toStringAsFixed(2)}',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
                child:
                    _WalletStat(label: 'Cash Earnings', amount: cashEarnings)),
            const SizedBox(width: 12),
            Expanded(
                child:
                    _WalletStat(label: 'Card Earnings', amount: cardEarnings)),
          ]),
          const SizedBox(height: 16),
          Tooltip(
            message: canWithdraw ? '' : 'Minimum ₦1,000',
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: canWithdraw ? onWithdraw : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF3ECF8E),
                  foregroundColor: Colors.black,
                ),
                icon: const Icon(Icons.account_balance_outlined, size: 18),
                label: const Text('Withdraw'),
              ),
            ),
          ),
        ]),
      );
}

class _WalletStat extends StatelessWidget {
  final String label;
  final double amount;
  const _WalletStat({required this.label, required this.amount});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 3),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text('₦${amount.toStringAsFixed(2)}',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w600)),
          ),
        ],
      );
}

class _FareStats extends StatelessWidget {
  final double avgFare;
  final int totalTrips;
  const _FareStats({required this.avgFare, required this.totalTrips});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: cs.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cs.border, width: 0.5),
      ),
      child: Row(children: [
        Expanded(
          child: Text('Avg fare: ₦${avgFare.toStringAsFixed(0)}',
              style: TextStyle(color: cs.textSecondary, fontSize: 12)),
        ),
        Text('$totalTrips total trips',
            style: TextStyle(color: cs.textSecondary, fontSize: 12)),
      ]),
    );
  }
}

class _TransactionHistory extends StatelessWidget {
  const _TransactionHistory();

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const _EmptyTransactions();
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('drivers')
          .doc(uid)
          .collection('transactions')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const _EmptyTransactions();
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final transactions = snapshot.data?.docs ?? [];
        if (transactions.isEmpty) return const _EmptyTransactions();
        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: transactions.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, index) =>
              _TransactionTile(data: transactions[index].data()),
        );
      },
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final Map<String, dynamic> data;
  const _TransactionTile({required this.data});

  DateTime? get _createdAt {
    final value = data['createdAt'];
    if (value is Timestamp) return value.toDate();
    if (value is String) return DateTime.tryParse(value);
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final credit = data['type'] == 'credit';
    final color = credit ? cs.appAccent : cs.appRed;
    final date = _createdAt;
    final dateLabel =
        date == null ? '' : '${date.day}/${date.month}/${date.year}';
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: cs.border, width: 0.5),
      ),
      child: Row(children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14),
            shape: BoxShape.circle,
          ),
          child: Icon(credit ? Icons.arrow_downward : Icons.arrow_upward,
              color: color, size: 18),
        ),
        const SizedBox(width: 12),
        Expanded(
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(data['description'] as String? ?? 'Wallet transaction',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600)),
            if (dateLabel.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(dateLabel,
                  style: TextStyle(color: cs.textSecondary, fontSize: 11)),
            ],
          ]),
        ),
        const SizedBox(width: 8),
        Text(
            '${credit ? '+' : '-'}₦${_EarningsScreenState._amount(data['amount']).toStringAsFixed(2)}',
            style: TextStyle(color: color, fontWeight: FontWeight.bold)),
      ]),
    );
  }
}

class _EmptyTransactions extends StatelessWidget {
  const _EmptyTransactions();

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Center(
          child: Column(children: [
            Icon(Icons.account_balance_wallet_outlined,
                color: Theme.of(context).colorScheme.textSecondary, size: 34),
            const SizedBox(height: 8),
            Text('No transactions yet',
                style: TextStyle(
                    color: Theme.of(context).colorScheme.textSecondary)),
          ]),
        ),
      );
}

class _ChartView extends StatelessWidget {
  final List<BarChartGroupData> bars;
  final String label;
  const _ChartView({required this.bars, required this.label});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final hasData = bars.any((bar) => bar.barRods.first.toY > 0);
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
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
                ))
              : Center(
                  child: Text('No trips yet',
                      style: TextStyle(color: cs.textSecondary))),
        ),
      ]),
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
          borderRadius: BorderRadius.circular(10),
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
