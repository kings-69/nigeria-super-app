import 'package:flutter/material.dart';
import '../../widgets/app_back_button.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared/shared.dart';
import 'bank_account_screen.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  bool _loading = true;
  bool _withdrawing = false;
  double _balance = 0;
  double _pendingCommission = 0;
  double _totalEarned = 0;
  Map<String, dynamic>? _bankAccount;
  List<Map<String, dynamic>> _history = [];

  static const _minWithdrawal = 1000.0;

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
      final doc =
          await FirebaseFirestore.instance.collection('drivers').doc(uid).get();
      final d = doc.data() ?? {};
      final wallet = d['wallet'] as Map<String, dynamic>? ?? {};
      final histSnap = await FirebaseFirestore.instance
          .collection('withdrawals')
          .doc(uid)
          .collection('requests')
          .orderBy('created_at', descending: true)
          .limit(20)
          .get();
      if (mounted) {
        setState(() {
          _balance = (wallet['balance'] ?? 0).toDouble();
          _pendingCommission = (wallet['pending_commission'] ?? 0).toDouble();
          _totalEarned = (wallet['total_earned'] ?? 0).toDouble();
          _bankAccount = d['bank_account'] as Map<String, dynamic>?;
          _history = histSnap.docs.map((d) => d.data()).toList();
          _loading = false;
        });
      }
    } catch (e, s) {
      await LoggerService.error('WalletScreen', 'load_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _withdraw() async {
    if (_bankAccount == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please add a bank account first')),
      );
      return;
    }
    final netBalance = _balance - _pendingCommission;
    if (netBalance < _minWithdrawal) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Please complete more trips before withdrawing')),
      );
      return;
    }
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Confirm Withdrawal'),
        content: Text(
          'Commission ₦${_pendingCommission.toStringAsFixed(0)} will be deducted.\n\n'
          'You will receive: ₦${netBalance.toStringAsFixed(0)}\n'
          'To: ${_bankAccount!['bank_name']} • ${_bankAccount!['account_number']}',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Withdraw')),
        ],
      ),
    );
    if (confirmed != true) return;

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    setState(() => _withdrawing = true);
    try {
      final db = FirebaseFirestore.instance;
      final now = DateTime.now();

      // SECURITY: Client only submits a withdrawal REQUEST.
      // The Cloud Function (onWithdrawalRequested) reads the driver's actual
      // wallet balance from Firestore server-side, deducts pending_commission,
      // verifies the net amount >= minimum, then calls Paystack Transfer API
      // and updates wallet.balance via Admin SDK. The client-side balance
      // shown here is display-only and is NOT trusted by the backend.
      final ref = db
          .collection('withdrawals')
          .doc(uid)
          .collection('requests')
          .doc(now.millisecondsSinceEpoch.toString());
      await ref.set({
        'status': 'pending',
        'created_at': now.toIso8601String(),
        'driver_id': uid,
        // Do NOT send amount from client — backend calculates it from wallet
      });

      await LoggerService.info('WalletScreen', 'withdrawal_requested',
          userId: uid,
          appName: 'driver');
      if (mounted) {
        setState(() => _withdrawing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Withdrawal request submitted!')),
        );
        _load();
      }
    } catch (e, s) {
      await LoggerService.error('WalletScreen', 'withdrawal_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      if (mounted) {
        setState(() => _withdrawing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Something went wrong. Please try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final netBalance = _balance - _pendingCommission;
    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: const Text('Wallet'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const BankAccountScreen()))
                .then((_) => _load()),
            icon: Icon(Icons.account_balance_outlined,
                color: cs.primary, size: 18),
            label: Text('Bank', style: TextStyle(color: cs.primary)),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _load,
                    child: SingleChildScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [AppTheme.primary, Color(0xFF9C94FF)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Available Balance',
                                      style: TextStyle(
                                          color: Colors.white70, fontSize: 13)),
                                  const SizedBox(height: 6),
                                  Text(
                                      '₦${netBalance.clamp(0, double.infinity).toStringAsFixed(0)}',
                                      style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 32,
                                          fontWeight: FontWeight.bold)),
                                  if (_pendingCommission > 0) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                        '₦${_pendingCommission.toStringAsFixed(0)} commission owed (cash trips)',
                                        style: const TextStyle(
                                            color: Colors.white60,
                                            fontSize: 12)),
                                  ],
                                ]),
                          ),
                          const SizedBox(height: 12),
                          Row(children: [
                            Expanded(
                                child: _StatCard(
                              label: 'Total Earned',
                              value: '₦${_totalEarned.toStringAsFixed(0)}',
                              color: cs.appAccent,
                            )),
                            const SizedBox(width: 10),
                            Expanded(
                                child: _StatCard(
                              label: 'Pending Commission',
                              value:
                                  '₦${_pendingCommission.toStringAsFixed(0)}',
                              color: cs.appOrange,
                            )),
                          ]),
                          const SizedBox(height: 20),
                          if (_bankAccount != null)
                            Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: cs.card,
                                borderRadius: BorderRadius.circular(12),
                                border:
                                    Border.all(color: cs.border, width: 0.5),
                              ),
                              child: Row(children: [
                                Icon(Icons.account_balance,
                                    color: cs.primary, size: 20),
                                const SizedBox(width: 10),
                                Expanded(
                                    child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                      Text(_bankAccount!['bank_name'] ?? '',
                                          style: const TextStyle(
                                              fontWeight: FontWeight.w600,
                                              fontSize: 13)),
                                      Text(
                                          '${_bankAccount!['account_number']} • ${_bankAccount!['account_name']}',
                                          style: TextStyle(
                                              color: cs.textSecondary,
                                              fontSize: 12)),
                                    ])),
                              ]),
                            )
                          else
                            GestureDetector(
                              onTap: () => Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                          builder: (_) =>
                                              const BankAccountScreen()))
                                  .then((_) => _load()),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: cs.appOrange.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                      color:
                                          cs.appOrange.withValues(alpha: 0.4)),
                                ),
                                child: Row(children: [
                                  Icon(Icons.warning_amber_rounded,
                                      color: cs.appOrange, size: 20),
                                  const SizedBox(width: 10),
                                  Text('Add bank account to withdraw',
                                      style: TextStyle(
                                          color: cs.appOrange,
                                          fontWeight: FontWeight.w600)),
                                ]),
                              ),
                            ),
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              onPressed:
                                  (_withdrawing || netBalance < _minWithdrawal)
                                      ? null
                                      : _withdraw,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.accent,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                              ),
                              child: _withdrawing
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                          strokeWidth: 2, color: Colors.black))
                                  : Text(
                                      netBalance < _minWithdrawal
                                          ? 'Minimum ₦${_minWithdrawal.toStringAsFixed(0)} to withdraw'
                                          : 'Withdraw ₦${netBalance.toStringAsFixed(0)}',
                                      style: const TextStyle(
                                          color: Colors.black,
                                          fontWeight: FontWeight.bold),
                                    ),
                            ),
                          ),
                          if (_history.isNotEmpty) ...[
                            const SizedBox(height: 28),
                            const Text('Withdrawal History',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 12),
                            ..._history.map((h) => _HistoryTile(data: h)),
                          ],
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

class _StatCard extends StatelessWidget {
  final String label, value;
  final Color color;
  const _StatCard(
      {required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 0.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(color: cs.textSecondary, fontSize: 11)),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value,
              style: TextStyle(
                  color: color, fontSize: 16, fontWeight: FontWeight.bold)),
        ),
      ]),
    );
  }
}

class _HistoryTile extends StatelessWidget {
  final Map<String, dynamic> data;
  const _HistoryTile({required this.data});
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final status = data['status'] as String? ?? 'pending';
    final color = status == 'completed'
        ? cs.appAccent
        : status == 'failed'
            ? cs.appRed
            : cs.appOrange;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.border, width: 0.5),
      ),
      child: Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('₦${(data['amount'] ?? 0).toStringAsFixed(0)}',
              style: const TextStyle(fontWeight: FontWeight.bold)),
          Text('${data['bank_name']} • ${data['account_number']}',
              style: TextStyle(color: cs.textSecondary, fontSize: 12)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(status.toUpperCase(),
              style: TextStyle(
                  color: color, fontSize: 10, fontWeight: FontWeight.bold)),
        ),
      ]),
    );
  }
}
