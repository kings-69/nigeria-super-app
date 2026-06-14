import 'package:flutter/material.dart';
import '../../widgets/app_back_button.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared/shared.dart';

class ReferralScreen extends StatefulWidget {
  const ReferralScreen({super.key});
  @override
  State<ReferralScreen> createState() => _ReferralScreenState();
}

class _ReferralScreenState extends State<ReferralScreen> {
  String _code = '';
  List<Map<String, dynamic>> _referrals = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) {
        setState(() {
          _code = 'DRIVERDEMO';
          _loading = false;
        });
      }
      return;
    }
    try {
      final doc =
          await FirebaseFirestore.instance.collection('drivers').doc(uid).get();
      final snap = await FirebaseFirestore.instance
          .collection('drivers')
          .where('referred_by', isEqualTo: uid)
          .get();
      if (mounted) {
        setState(() {
          _code =
              doc.data()?['referral_code'] ?? uid.substring(0, 8).toUpperCase();
          _referrals = snap.docs.map((d) => d.data()).toList();
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _share() {
    Share.share(
      'Join me on RideApp as a driver! Use my referral code $_code and earn ₦500 after completing 10 trips. Download: https://rideapp.ng/driver',
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
          leading: const AppBackButton(), title: const Text('Referrals')),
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
                            gradient: const LinearGradient(
                              colors: [AppTheme.primary, Color(0xFF9C94FF)],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(children: [
                            const Text('Earn ₦500 per referral',
                                style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold)),
                            const SizedBox(height: 4),
                            const Text(
                                'When your referred driver completes 10 trips',
                                style: TextStyle(
                                    color: Colors.white70, fontSize: 13),
                                textAlign: TextAlign.center),
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 20, vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(_code,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 22,
                                          fontWeight: FontWeight.bold,
                                          letterSpacing: 4,
                                        )),
                                    const SizedBox(width: 12),
                                    GestureDetector(
                                      onTap: () {
                                        Clipboard.setData(
                                            ClipboardData(text: _code));
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(
                                          const SnackBar(
                                              content: Text('Code copied!')),
                                        );
                                      },
                                      child: const Icon(Icons.copy,
                                          color: Colors.white70, size: 20),
                                    ),
                                  ]),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: _share,
                              icon: const Icon(Icons.share, size: 18),
                              label: const Text('Share Code'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFF00D46A),
                                foregroundColor: Colors.black,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10)),
                              ),
                            ),
                          ]),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text('Referred Drivers',
                                style: TextStyle(
                                    fontSize: 16, fontWeight: FontWeight.w600)),
                            Text('${_referrals.length} total',
                                style: TextStyle(
                                    color: cs.textSecondary, fontSize: 13)),
                          ],
                        ),
                        const SizedBox(height: 12),
                        if (_referrals.isEmpty)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 32),
                            child: Text('No referrals yet. Share your code!',
                                style: TextStyle(color: cs.textSecondary)),
                          )
                        else
                          ..._referrals.map((r) => _ReferralTile(data: r)),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}

class _ReferralTile extends StatelessWidget {
  final Map<String, dynamic> data;
  const _ReferralTile({required this.data});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final trips = (data['total_trips'] ?? 0) as int;
    final qualified = trips >= 10;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.border, width: 0.5),
      ),
      child: Row(children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Center(
              child: Text(
            (data['name'] as String? ?? 'D')[0].toUpperCase(),
            style: TextStyle(color: cs.primary, fontWeight: FontWeight.bold),
          )),
        ),
        const SizedBox(width: 12),
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(data['name'] ?? 'Driver',
              style: const TextStyle(fontWeight: FontWeight.w600)),
          Text('$trips / 10 trips',
              style: TextStyle(color: cs.textSecondary, fontSize: 12)),
        ])),
        if (qualified)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: cs.appAccent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(6),
            ),
            child: Text('₦500 earned',
                style: TextStyle(
                    color: cs.appAccent,
                    fontSize: 11,
                    fontWeight: FontWeight.bold)),
          ),
      ]),
    );
  }
}
