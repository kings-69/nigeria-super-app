import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../widgets/app_back_button.dart';
import 'package:shared/shared.dart' hide AppTheme;
import '../../services/driver_ride_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/skeletons.dart';

class EarningsScreen extends StatefulWidget {
  const EarningsScreen({super.key});

  @override
  State<EarningsScreen> createState() => _EarningsScreenState();
}

class _EarningsScreenState extends State<EarningsScreen> {
  static const _minWithdrawal = 1000.0;
  final _rideService = DriverRideService();
  List<RideModel> _rides = [];
  double _walletBalance = 0;
  double _cashEarnings = 0;
  double _cardEarnings = 0;
  bool _loading = true;
  int _selectedTab = 0;

  @override
  void initState() {
    super.initState();
    _load();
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
      await LoggerService.error('EarningsScreen', 'load_earnings_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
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

  List<RideModel> get _tabRides {
    final now = DateTime.now();
    final from = switch (_selectedTab) {
      0 => DateTime(now.year, now.month, now.day),
      1 => now.subtract(const Duration(days: 7)),
      _ => DateTime(now.year, now.month, 1),
    };
    return _rides.where((ride) => ride.createdAt.isAfter(from)).toList();
  }

  double get _gross => _tabRides.fold(0.0, (total, ride) => total + ride.fare);
  double get _commission => _gross * AppConstants.commissionPercent;
  double get _net => _gross - _commission;

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: _loading
                    ? const EarningsScreenSkeleton()
                    : RefreshIndicator(
                        color: AppTheme.green,
                        onRefresh: _load,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.only(bottom: 24),
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                                  child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('Earnings',
                                            style: GoogleFonts.plusJakartaSans(
                                                color: text,
                                                fontSize: 28,
                                                fontWeight: FontWeight.w800)),
                                        const SizedBox(height: 6),
                                        Text(
                                            'Track your wallet, trips, and payouts',
                                            style: GoogleFonts.plusJakartaSans(
                                                color: glass.textSecondary,
                                                fontSize: 14)),
                                      ]),
                                ),
                                _WalletHero(
                                    balance: _walletBalance,
                                    cash: _cashEarnings,
                                    card: _cardEarnings,
                                    canWithdraw: _walletBalance >= _minWithdrawal,
                                    onWithdraw: () => context.push('/wallet')),
                                _TabPills(
                                    selected: _selectedTab,
                                    onChanged: (value) =>
                                        setState(() => _selectedTab = value)),
                                _SummaryCard(
                                    trips: _tabRides.length,
                                    gross: _gross,
                                    commission: _commission,
                                    net: _net),
                                Padding(
                                  padding:
                                      const EdgeInsets.fromLTRB(20, 18, 20, 12),
                                  child: Text('Recent Transactions',
                                      style: GoogleFonts.plusJakartaSans(
                                          color: text,
                                          fontSize: 16,
                                          fontWeight: FontWeight.w800)),
                                ),
                                const _TransactionHistory(),
                              ]),
                        ),
                      ),
              ),
            ),
            const Positioned(top: 8, left: 8, child: AppBackButton()),
          ],
        ),
      ),
    );
  }
}

class _WalletHero extends StatelessWidget {
  final double balance;
  final double cash;
  final double card;
  final bool canWithdraw;
  final VoidCallback onWithdraw;

  const _WalletHero(
      {required this.balance,
      required this.cash,
      required this.card,
      required this.canWithdraw,
      required this.onWithdraw});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final green = Theme.of(context).colorScheme.primary;
    return GlassCard(
      margin: const EdgeInsets.all(20),
      borderRadius: 24,
      padding: const EdgeInsets.all(24),
      child: Stack(children: [
        Positioned(
            top: -26,
            right: -20,
            child: Container(
                width: 86,
                height: 86,
                decoration: BoxDecoration(
                    color: green.withValues(alpha: 0.12),
                    shape: BoxShape.circle))),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Wallet Balance',
              style: GoogleFonts.plusJakartaSans(
                  color: glass.textSecondary, fontSize: 13)),
          const SizedBox(height: 5),
          Text('₦${balance.toStringAsFixed(2)}',
              style: GoogleFonts.plusJakartaSans(
                  color: green, fontSize: 40, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Text(
              'Cash ₦${cash.toStringAsFixed(0)} • Card ₦${card.toStringAsFixed(0)}',
              style: GoogleFonts.plusJakartaSans(
                  color: glass.textSecondary, fontSize: 12)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
                child: ElevatedButton(
                    onPressed: canWithdraw ? onWithdraw : null,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: canWithdraw
                            ? green
                            : glass.textSecondary.withValues(alpha: 0.24),
                        foregroundColor: Colors.black,
                        shape: const StadiumBorder(),
                        minimumSize: const Size.fromHeight(48)),
                    child: Text(canWithdraw ? 'Withdraw' : 'Min ₦1,000',
                        style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w800)))),
            const SizedBox(width: 10),
            Expanded(
                child: OutlinedButton(
                    onPressed: () {},
                    style: OutlinedButton.styleFrom(
                        foregroundColor: green,
                        side: BorderSide(color: green),
                        shape: const StadiumBorder(),
                        minimumSize: const Size.fromHeight(48)),
                    child: Text('History',
                        style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w800)))),
          ]),
        ]),
      ]),
    );
  }
}

class _TabPills extends StatelessWidget {
  final int selected;
  final ValueChanged<int> onChanged;
  const _TabPills({required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final green = Theme.of(context).colorScheme.primary;
    const tabs = ['Daily', 'Weekly', 'Monthly'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
          children: List.generate(tabs.length, (index) {
        final active = selected == index;
        return Padding(
          padding: const EdgeInsets.only(right: 10),
          child: GestureDetector(
            onTap: () => onChanged(index),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                  color: active ? green : glass.glassColor,
                  borderRadius: BorderRadius.circular(50),
                  border: active ? null : Border.all(color: glass.glassBorder)),
              child: Text(tabs[index],
                  style: GoogleFonts.plusJakartaSans(
                      color: active ? Colors.black : glass.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w800)),
            ),
          ),
        );
      })),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final int trips;
  final double gross;
  final double commission;
  final double net;
  const _SummaryCard(
      {required this.trips,
      required this.gross,
      required this.commission,
      required this.net});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      borderRadius: 20,
      padding: const EdgeInsets.all(20),
      child: Row(children: [
        _SummaryStat(value: '$trips', label: 'Trips'),
        const _DividerLine(),
        _SummaryStat(value: '₦${gross.toStringAsFixed(0)}', label: 'Gross'),
        const _DividerLine(),
        _SummaryStat(
            value: '₦${commission.toStringAsFixed(0)}', label: 'Commission'),
        const _DividerLine(),
        _SummaryStat(value: '₦${net.toStringAsFixed(0)}', label: 'Net'),
      ]),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String value;
  final String label;
  const _SummaryStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final text = Theme.of(context).colorScheme.onSurface;
    return Expanded(
        child: Column(children: [
      FittedBox(
          child: Text(value,
              style: GoogleFonts.plusJakartaSans(
                  color: text, fontSize: 18, fontWeight: FontWeight.w800))),
      const SizedBox(height: 4),
      Text(label,
          style: GoogleFonts.plusJakartaSans(
              color: glass.textSecondary, fontSize: 10)),
    ]));
  }
}

class _DividerLine extends StatelessWidget {
  const _DividerLine();
  @override
  Widget build(BuildContext context) => Container(
      width: 1,
      height: 36,
      color: Theme.of(context).extension<GlassTheme>()!.glassBorder);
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
        if (snapshot.hasError) {
          return const _EmptyTransactions();
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final transactions = snapshot.data?.docs ?? [];
        if (transactions.isEmpty) {
          return const _EmptyTransactions();
        }
        return Column(
            children: transactions
                .map((doc) => _TransactionTile(data: doc.data()))
                .toList());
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
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final credit = data['type'] == 'credit';
    final color = credit ? AppTheme.green : AppTheme.danger;
    final date = _createdAt;
    final dateLabel =
        date == null ? '' : '${date.day}/${date.month}/${date.year}';
    final amount = _EarningsScreenState._amount(data['amount']);
    return GlassCard(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      borderRadius: 16,
      padding: const EdgeInsets.all(14),
      child: Row(children: [
        Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(12)),
            child: Icon(
                credit
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                color: Colors.white,
                size: 20)),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(data['description'] as String? ?? 'Wallet transaction',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                  fontSize: 14, fontWeight: FontWeight.w800)),
          if (dateLabel.isNotEmpty)
            Text(dateLabel,
                style: GoogleFonts.plusJakartaSans(
                    color: glass.textSecondary, fontSize: 11)),
        ])),
        Text('${credit ? '+' : '-'}₦${amount.toStringAsFixed(2)}',
            style: GoogleFonts.plusJakartaSans(
                color: color, fontSize: 16, fontWeight: FontWeight.w800)),
      ]),
    );
  }
}

class _EmptyTransactions extends StatelessWidget {
  const _EmptyTransactions();

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Center(
          child: Column(children: [
        Icon(Icons.account_balance_wallet_outlined,
            color: glass.textSecondary, size: 42),
        const SizedBox(height: 8),
        Text('No transactions yet',
            style: GoogleFonts.plusJakartaSans(color: glass.textSecondary)),
      ])),
    );
  }
}
