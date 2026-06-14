import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared/shared.dart' show RideModel;
import '../shared/app_colors.dart';
import '../shared/constants.dart';
import '../shared/logger_service.dart';
import '../shared/star_rating_widget.dart';

class DriverShell extends StatefulWidget {
  const DriverShell({super.key});
  @override
  State<DriverShell> createState() => _DriverShellState();
}

class _DriverShellState extends State<DriverShell> {
  int _tab = 0;
  List<RideModel> _incoming = [];
  StreamSubscription? _ridesSub;
  bool _connecting = true;
  bool _streamError = false;
  String _driverName = 'Driver';
  double _rating = 0;
  int _totalTrips = 0;
  double _todayEarnings = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _ridesSub?.cancel();
    _goOffline();
    super.dispose();
  }

  Future<void> _init() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) setState(() => _connecting = false);
      return;
    }
    await Future.wait([_loadProfile(uid), _loadEarnings(uid), _goOnline()]);
  }

  Future<void> _loadProfile(String uid) async {
    try {
      final doc =
          await FirebaseFirestore.instance.collection('drivers').doc(uid).get();
      if (!doc.exists || !mounted) return;
      final d = doc.data()!;
      setState(() {
        _driverName = d['name'] ?? 'Driver';
        _rating = (d['averageRating'] ?? 0).toDouble();
        _totalTrips = (d['totalTrips'] ?? 0) as int;
      });
    } catch (e, s) {
      LoggerService.error('DriverShell', 'load_profile_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'main');
    }
  }

  Future<void> _loadEarnings(String uid) async {
    try {
      final today = DateTime.now();
      final start =
          DateTime(today.year, today.month, today.day).toIso8601String();
      final snap = await FirebaseFirestore.instance
          .collection('rides')
          .where('driver_id', isEqualTo: uid)
          .where('status', isEqualTo: RideStatus.completed.name)
          .where('created_at', isGreaterThanOrEqualTo: start)
          .get();
      if (!mounted) return;
      final cut = 1 - AppConstants.commissionPercent;
      setState(() => _todayEarnings = snap.docs.fold(0.0,
          (acc, d) => acc + ((d.data()['fare'] ?? 0) as num).toDouble() * cut));
    } catch (e, s) {
      LoggerService.error('DriverShell', 'load_earnings_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'main');
    }
  }

  Future<void> _goOnline() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final pos = await Geolocator.getCurrentPosition()
          .timeout(const Duration(seconds: 5));
      await FirebaseFirestore.instance.collection('drivers').doc(uid).update({
        'isOnline': true,
        'lat': pos.latitude,
        'lng': pos.longitude,
        'lastSeen': DateTime.now().toIso8601String(),
      });
    } catch (e, s) {
      LoggerService.error('DriverShell', 'go_online_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'main');
    }
    _ridesSub = FirebaseFirestore.instance
        .collection('rides')
        .where('status', isEqualTo: RideStatus.requested.name)
        .orderBy('created_at', descending: true)
        .limit(10)
        .snapshots()
        .listen(
      (snap) {
        if (mounted) {
          setState(() {
            _incoming =
                snap.docs.map((d) => RideModel.fromMap(d.data())).toList();
            _streamError = false;
            _connecting = false;
          });
        }
      },
      onError: (_) {
        if (mounted) {
          setState(() {
            _streamError = true;
            _connecting = false;
          });
        }
      },
    );
    if (mounted) setState(() => _connecting = false);
  }

  Future<void> _goOffline() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      await FirebaseFirestore.instance
          .collection('drivers')
          .doc(uid)
          .update({'isOnline': false});
    } catch (e, s) {
      LoggerService.error('DriverShell', 'go_offline_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'main');
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldExit = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Exit App'),
            content: const Text('Are you sure you want to exit?'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Exit'),
              ),
            ],
          ),
        );
        if (shouldExit == true) SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(
            children: [
              Expanded(child: _buildTab()),
              _buildBottomNav(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTab() {
    switch (_tab) {
      case 1:
        return _buildEarnings();
      case 2:
        return const _PlaceholderTab(
            icon: Icons.history_rounded, title: 'Trip History');
      case 3:
        return _buildProfile();
      default:
        return _buildHome();
    }
  }

  Widget _buildHome() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Good day,',
                  style:
                      TextStyle(color: AppColors.textSecondary, fontSize: 13)),
              Text(_driverName,
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w600)),
            ]),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [AppColors.primary, AppColors.accent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                  child: Text(
                _driverName.isNotEmpty ? _driverName[0].toUpperCase() : 'D',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold),
              )),
            ),
          ]),
          const SizedBox(height: 16),
          // Status badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: AppColors.accent.withValues(alpha: 0.3), width: 0.5),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                      color: AppColors.accent, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              const Text('Online — accepting rides',
                  style: TextStyle(
                      color: AppColors.accent,
                      fontSize: 12,
                      fontWeight: FontWeight.w500)),
            ]),
          ),
          const SizedBox(height: 16),
          // Earnings card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                  colors: [AppColors.primary, Color(0xFF9C94FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Today's Earnings",
                            style:
                                TextStyle(color: Colors.white70, fontSize: 12)),
                        const SizedBox(height: 4),
                        Text('₦${_todayEarnings.toStringAsFixed(0)}',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 28,
                                fontWeight: FontWeight.bold)),
                      ]),
                  Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                    const Text('Rating',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                    const SizedBox(height: 4),
                    StarDisplay(rating: _rating, size: 14),
                  ]),
                ]),
          ),
          const SizedBox(height: 20),
          const Text('Incoming Requests',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          if (_connecting)
            const Center(
                child: CircularProgressIndicator(color: AppColors.primary))
          else if (_streamError)
            _fallback(Icons.wifi_off, 'Connection error. Check internet.')
          else if (_incoming.isEmpty)
            _fallback(Icons.radar, 'No incoming requests right now.')
          else
            ..._incoming.map((r) => _RideCard(ride: r)),
        ],
      ),
    );
  }

  Widget _fallback(IconData icon, String msg) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border, width: 0.5)),
        child: Column(children: [
          Icon(icon, color: AppColors.primary, size: 36),
          const SizedBox(height: 10),
          Text(msg,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: AppColors.textSecondary, fontSize: 13)),
        ]),
      );

  Widget _buildEarnings() => const Center(
        child:
            _PlaceholderTab(icon: Icons.bar_chart_rounded, title: 'Earnings'),
      );

  Widget _buildProfile() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                colors: [AppColors.primary, AppColors.accent],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Center(
              child: Text(
            _driverName.isNotEmpty ? _driverName[0].toUpperCase() : 'D',
            style: const TextStyle(
                color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
          )),
        ),
        const SizedBox(height: 12),
        Text(_driverName,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        StarDisplay(rating: _rating),
        const SizedBox(height: 4),
        Text('$_totalTrips trips',
            style:
                const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
        const SizedBox(height: 32),
        ListTile(
          leading: const Icon(Icons.logout, color: AppColors.red, size: 20),
          title: const Text('Logout',
              style: TextStyle(color: AppColors.red, fontSize: 14)),
          onTap: () async {
            final router = GoRouter.of(context);
            await _goOffline();
            await FirebaseAuth.instance.signOut();
            router.go('/landing');
          },
        ),
      ]),
    );
  }

  Widget _buildBottomNav() {
    final tabs = [
      (Icons.home_rounded, 'Home'),
      (Icons.bar_chart_rounded, 'Earnings'),
      (Icons.history_rounded, 'History'),
      (Icons.person_outline_rounded, 'Profile'),
    ];
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(tabs.length, (i) {
          final selected = _tab == i;
          return GestureDetector(
            onTap: () => setState(() => _tab = i),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.accent.withValues(alpha: 0.15)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(tabs[i].$1,
                    color:
                        selected ? AppColors.accent : AppColors.textSecondary,
                    size: 22),
              ),
              const SizedBox(height: 2),
              Text(tabs[i].$2,
                  style: TextStyle(
                    color:
                        selected ? AppColors.accent : AppColors.textSecondary,
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  )),
            ]),
          );
        }),
      ),
    );
  }
}

class _PlaceholderTab extends StatelessWidget {
  final IconData icon;
  final String title;
  const _PlaceholderTab({required this.icon, required this.title});
  @override
  Widget build(BuildContext context) => Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: AppColors.accent, size: 56),
          const SizedBox(height: 16),
          Text(title,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          const Text('Coming soon',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 14)),
        ]),
      );
}

class _RideCard extends StatelessWidget {
  final RideModel ride;
  const _RideCard({required this.ride});
  @override
  Widget build(BuildContext context) {
    final pickup = ride.pickupLocation.split('|')[0];
    final dest = ride.destination.split('|')[0];
    final icon = ride.rideType.name == 'car'
        ? '🚗'
        : ride.rideType.name == 'bike'
            ? '🏍'
            : '🛺';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: AppColors.card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.primary.withValues(alpha: 0.3))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(children: [
            Text(icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Text(ride.rideType.name.toUpperCase(),
                style: const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12)),
          ]),
          Text('₦${ride.fare.toStringAsFixed(0)}',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          const Icon(Icons.circle, color: AppColors.primary, size: 9),
          const SizedBox(width: 8),
          Expanded(
              child: Text(pickup,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis)),
        ]),
        Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Container(width: 1, height: 12, color: AppColors.border)),
        Row(children: [
          const Icon(Icons.square_rounded, color: AppColors.accent, size: 9),
          const SizedBox(width: 8),
          Expanded(
              child: Text(dest,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis)),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
              child: ElevatedButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Ride accepted!')),
            ),
            style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                padding: const EdgeInsets.symmetric(vertical: 12),
                minimumSize: Size.zero),
            child: const Text('Accept',
                style: TextStyle(
                    color: Colors.black, fontWeight: FontWeight.bold)),
          )),
          const SizedBox(width: 10),
          Expanded(
              child: OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
                side: const BorderSide(color: AppColors.border),
                padding: const EdgeInsets.symmetric(vertical: 12),
                minimumSize: Size.zero),
            child: const Text('Decline',
                style: TextStyle(color: AppColors.textSecondary)),
          )),
        ]),
      ]),
    );
  }
}
