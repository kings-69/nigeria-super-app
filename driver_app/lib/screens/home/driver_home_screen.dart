import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared/shared.dart';
import '../../services/driver_ride_service.dart';
import '../trip/active_trip_screen.dart';
import '../earnings/earnings_screen.dart';
import '../history/trip_history_screen.dart';
import '../support/support_screen.dart';
import '../profile/driver_profile_screen.dart';
import '../referral/referral_screen.dart';
import '../incentives/incentives_screen.dart';
import '../peak/peak_hours_screen.dart';
import '../ratings/ratings_screen.dart';
import '../settings/settings_screen.dart';

class DriverHomeScreen extends StatefulWidget {
  const DriverHomeScreen({super.key});
  @override
  State<DriverHomeScreen> createState() => _DriverHomeScreenState();
}

class _DriverHomeScreenState extends State<DriverHomeScreen> {
  final _rideService = DriverRideService();
  int _tab = 0;
  List<RideModel> _incoming = [];
  List<RideModel> _recent = [];
  StreamSubscription? _ridesSub;
  StreamSubscription<Position>? _locationSub;
  DateTime? _lastLocationUpdate;
  bool _connecting = true;
  bool _streamError = false;
  bool _isOnline = false; // Driver starts OFFLINE
  bool _togglingOnline = false;
  bool _isVehicleFull = false;
  bool _togglingFull = false;
  bool _isUnderReview = false;
  String _driverName = 'Driver';
  double _rating = 0;
  int _totalTrips = 0;
  double _todayEarnings = 0;
  int _todayTrips = 0;
  String _vehiclePlate = '—';
  String _vehicleType = 'car';

  @override
  void initState() {
    super.initState();
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
    ));
    _init();
  }

  @override
  void dispose() {
    _ridesSub?.cancel();
    _locationSub?.cancel();
    // Only set offline if currently online — don't interrupt active trips
    if (_isOnline) _rideService.setOnlineStatus(false);
    super.dispose();
  }

  Future<void> _init() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _connecting = false);
      return;
    }
    await Future.wait([
      _loadProfile(user.uid),
      _loadTodayEarnings(user.uid),
      _loadRecent(),
    ]);
    if (mounted) setState(() => _connecting = false);
  }

  Future<void> _loadProfile(String uid) async {
    try {
      final doc =
          await FirebaseFirestore.instance.collection('drivers').doc(uid).get();
      if (!doc.exists || !mounted) return;
      final d = doc.data()!;
      setState(() {
        _driverName = d['name'] ?? 'Driver';
        _rating = (d['rating'] ?? 0).toDouble();
        _totalTrips = (d['total_trips'] ?? 0) as int;
        _vehiclePlate = d['vehicle_plate'] ?? '—';
        _vehicleType = d['vehicle_type'] ?? 'car';
        _isVehicleFull = d['is_vehicle_full'] ?? false;
        _isUnderReview = d['status'] == 'under_review';
      });
    } catch (e, s) {
      await LoggerService.error('DriverHome', 'load_profile_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s);
    }
  }

  Future<void> _loadTodayEarnings(String uid) async {
    try {
      final today = DateTime.now();
      final start = DateTime(today.year, today.month, today.day);
      final snap = await FirebaseFirestore.instance
          .collection('rides')
          .where('driver_id', isEqualTo: uid)
          .where('status', isEqualTo: RideStatus.completed.name)
          .where('created_at', isGreaterThanOrEqualTo: start.toIso8601String())
          .get();
      if (!mounted) return;
      final cut = 1 - AppConstants.commissionPercent;
      setState(() {
        _todayTrips = snap.docs.length;
        _todayEarnings = snap.docs.fold(
            0.0,
            (acc, d) =>
                acc + ((d.data()['fare'] ?? 0) as num).toDouble() * cut);
      });
    } catch (e, s) {
      await LoggerService.error('DriverHome', 'load_earnings_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s);
    }
  }

  Future<void> _loadRecent() async {
    try {
      final trips = await _rideService.getCompletedRides();
      if (mounted) setState(() => _recent = trips.take(3).toList());
    } catch (e, s) {
      await LoggerService.error('DriverHome', 'load_recent_failed',
          errorMessage: e.toString(), stackTrace: s);
    }
  }

  /// Toggle online/offline. If going online, start GPS + ride stream.
  /// If going offline, stop stream but keep any active trip running.
  Future<void> _toggleOnline() async {
    if (_togglingOnline) return;
    setState(() => _togglingOnline = true);

    final goingOnline = !_isOnline;

    try {
      if (goingOnline) {
        double? lat, lng;
        try {
          final pos = await Geolocator.getCurrentPosition()
              .timeout(const Duration(seconds: 5));
          lat = pos.latitude;
          lng = pos.longitude;
        } catch (_) {}

        await _rideService.setOnlineStatus(true, lat: lat, lng: lng);

        // Start GPS tracking
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null) {
          _locationSub = Geolocator.getPositionStream(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.high,
              distanceFilter: 20,
            ),
          ).listen((pos) async {
            final now = DateTime.now();
            if (_lastLocationUpdate != null &&
                now.difference(_lastLocationUpdate!).inSeconds < 10) {
              return;
            }
            _lastLocationUpdate = now;
            try {
              await FirebaseFirestore.instance
                  .collection('drivers')
                  .doc(uid)
                  .update({
                'lat': pos.latitude,
                'lng': pos.longitude,
                'updatedAt': now.toIso8601String(),
              });
            } catch (_) {}
          });
        }

        // Start incoming ride stream
        _ridesSub = _rideService.incomingRidesStream().listen(
          (rides) {
            if (mounted) {
              setState(() {
                _incoming = rides;
                _streamError = false;
              });
            }
          },
          onError: (_) {
            if (mounted) setState(() => _streamError = true);
          },
        );
      } else {
        // Going offline — stop streams, clear incoming list, reset vehicle full
        await _rideService.setOnlineStatus(false);
        _ridesSub?.cancel();
        _ridesSub = null;
        _locationSub?.cancel();
        _locationSub = null;
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null) {
          try {
            await FirebaseFirestore.instance
                .collection('drivers')
                .doc(uid)
                .update({'is_vehicle_full': false});
          } catch (_) {}
        }
      }

      if (mounted) {
        setState(() {
          _isOnline = goingOnline;
          if (!goingOnline) {
            _incoming = [];
            _isVehicleFull = false;
          }
          _streamError = false;
        });
      }
    } catch (e, s) {
      await LoggerService.error('DriverHome', 'toggle_online_failed',
          errorMessage: e.toString(), stackTrace: s);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text(
                  'Could not go ${goingOnline ? 'online' : 'offline'}. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _togglingOnline = false);
    }
  }

  Future<void> _toggleVehicleFull() async {
    if (_togglingFull || !_isOnline) return;
    setState(() => _togglingFull = true);
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final newVal = !_isVehicleFull;
    try {
      await FirebaseFirestore.instance.collection('drivers').doc(uid).update({
        'is_vehicle_full': newVal,
      });
      if (mounted) {
        setState(() {
          _isVehicleFull = newVal;
        });
      }
    } catch (e, s) {
      await LoggerService.error('DriverHome', 'toggle_vehicle_full_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Something went wrong. Please try again.')),
        );
      }
    } finally {
      if (mounted) setState(() => _togglingFull = false);
    }
  }

  Future<void> _acceptRide(RideModel ride) async {
    try {
      await _rideService.acceptRide(ride.id);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text('Could not accept ride. Please try again.')));
      }
      return;
    }
    if (!mounted) return;
    Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ActiveTripScreen(
            ride: ride,
            passengerName: 'Passenger',
            passengerPhone: '+2348012345678',
          ),
        ));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _buildTab()),
            _buildBottomNav(),
          ],
        ),
      ),
    );
  }

  Widget _buildTab() {
    switch (_tab) {
      case 1:
        return const EarningsScreen();
      case 2:
        return const TripHistoryScreen();
      case 3:
        return const SupportScreen();
      default:
        return _buildHome();
    }
  }

  Widget _buildHome() {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 20),
              _buildOnlineToggle(),
              const SizedBox(height: 16),
              _buildEarningsCard(),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(child: _buildRatingCard()),
                const SizedBox(width: 12),
                Expanded(child: _buildVehicleCard()),
              ]),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                    child: _QuickCard(
                  icon: Icons.people_outline,
                  label: 'Referrals',
                  sub: 'Earn ₦500/driver',
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const ReferralScreen())),
                )),
                const SizedBox(width: 12),
                Expanded(
                    child: _QuickCard(
                  icon: Icons.emoji_events_outlined,
                  label: 'Incentives',
                  sub: 'Active challenges',
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const IncentivesScreen())),
                )),
              ]),
              const SizedBox(height: 12),
              Row(children: [
                Expanded(
                    child: _QuickCard(
                  icon: Icons.schedule,
                  label: 'Peak Hours',
                  sub: 'Best times to drive',
                  onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (_) => const PeakHoursScreen())),
                )),
                const SizedBox(width: 12),
                Expanded(
                    child: _QuickCard(
                  icon: Icons.star_outline,
                  label: 'My Ratings',
                  sub: '${_rating.toStringAsFixed(1)} avg',
                  onTap: () => Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const RatingsScreen())),
                )),
              ]),
              const SizedBox(height: 20),
              Text('Incoming Requests',
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 12),
              _buildIncoming(),
              if (_recent.isNotEmpty) ...[
                const SizedBox(height: 20),
                Text('Recent Trips',
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                ..._recent.map((r) => _RecentTile(ride: r)),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    final cs = Theme.of(context).colorScheme;
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(greeting,
              style: TextStyle(color: cs.textSecondary, fontSize: 13)),
          const SizedBox(height: 2),
          Text(_driverName,
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
        ]),
        Row(children: [
          IconButton(
            icon: Icon(Icons.settings_outlined, color: cs.textSecondary),
            onPressed: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
          GestureDetector(
            onTap: () => Navigator.push(context,
                MaterialPageRoute(builder: (_) => const DriverProfileScreen())),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.primary, AppTheme.accent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Center(
                child: Text(
                  _driverName.isNotEmpty ? _driverName[0].toUpperCase() : 'D',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ),
        ]),
      ],
    );
  }

  /// Hero online/offline toggle button — 3 states: OFFLINE / VEHICLE FULL / ONLINE
  Widget _buildOnlineToggle() {
    final cs = Theme.of(context).colorScheme;

    // Under review — block going online
    if (_isUnderReview) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: cs.appRed.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(20),
          border:
              Border.all(color: cs.appRed.withValues(alpha: 0.4), width: 1.5),
        ),
        child: Column(children: [
          Icon(Icons.gpp_bad_outlined, color: cs.appRed, size: 36),
          const SizedBox(height: 10),
          Text('Your account is under review.',
              style: TextStyle(
                  color: cs.appRed, fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text('Contact support to resume driving.',
              style: TextStyle(
                  color: cs.appRed.withValues(alpha: 0.8), fontSize: 12)),
        ]),
      );
    }

    // Determine active color by state
    final Color activeColor;
    final String label;
    final String sublabel;
    final IconData stateIcon;
    if (!_isOnline) {
      activeColor = cs.textSecondary;
      label = 'GO ONLINE';
      sublabel = '🔴 OFFLINE — not visible, no requests';
      stateIcon = Icons.wifi_off_rounded;
    } else if (_isVehicleFull) {
      activeColor = cs.appOrange;
      label = 'SEATS AVAILABLE';
      sublabel = '🟡 VEHICLE FULL — visible, no requests';
      stateIcon = Icons.airline_seat_recline_normal;
    } else {
      activeColor = AppTheme.accent;
      label = 'GO OFFLINE';
      sublabel = '🟢 ONLINE — visible, accepting requests';
      stateIcon = Icons.wifi_rounded;
    }

    return Column(children: [
      // Main online/offline toggle
      GestureDetector(
        onTap: _togglingOnline ? null : _toggleOnline,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 18),
          decoration: BoxDecoration(
            color: activeColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: activeColor.withValues(alpha: 0.4), width: 1.5),
          ),
          child: Column(children: [
            _togglingOnline
                ? SizedBox(
                    height: 36,
                    width: 36,
                    child: CircularProgressIndicator(
                        color: activeColor, strokeWidth: 3))
                : Container(
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: activeColor.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                      border: Border.all(color: activeColor, width: 2),
                    ),
                    child: Icon(stateIcon, color: activeColor, size: 28),
                  ),
            const SizedBox(height: 10),
            Text(label,
                style: TextStyle(
                    color: activeColor,
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1.1)),
            const SizedBox(height: 4),
            Text(sublabel,
                style: TextStyle(
                    color: activeColor.withValues(alpha: 0.8), fontSize: 11)),
          ]),
        ),
      ),
      // Vehicle Full toggle — only shown when online
      if (_isOnline) ...[
        const SizedBox(height: 10),
        GestureDetector(
          onTap: _togglingFull ? null : _toggleVehicleFull,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: _isVehicleFull
                  ? cs.appOrange.withValues(alpha: 0.15)
                  : cs.card,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _isVehicleFull ? cs.appOrange : cs.border,
                width: _isVehicleFull ? 1.5 : 0.5,
              ),
            ),
            child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              _togglingFull
                  ? SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                          color: cs.appOrange, strokeWidth: 2))
                  : Icon(
                      _isVehicleFull
                          ? Icons.airline_seat_recline_normal
                          : Icons.event_seat_outlined,
                      color: _isVehicleFull ? cs.appOrange : cs.textSecondary,
                      size: 20,
                    ),
              const SizedBox(width: 8),
              Text(
                _isVehicleFull
                    ? 'VEHICLE FULL — Tap for Seats Available'
                    : 'VEHICLE FULL',
                style: TextStyle(
                  color: _isVehicleFull ? cs.appOrange : cs.textSecondary,
                  fontSize: 13,
                  fontWeight:
                      _isVehicleFull ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ]),
          ),
        ),
      ],
    ]);
  }

  Widget _buildEarningsCard() => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [AppTheme.primary, Color(0xFF9C94FF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
        ),
        child:
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text("Today's Earnings",
                style: TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 4),
            Text('₦${_todayEarnings.toStringAsFixed(0)}',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold)),
          ]),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            const Text('Trips today',
                style: TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 4),
            Text('$_todayTrips',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold)),
          ]),
        ]),
      );

  Widget _buildRatingCard() {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.border, width: 0.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Rating', style: TextStyle(color: cs.textSecondary, fontSize: 11)),
        const SizedBox(height: 6),
        Row(children: [
          const Text('⭐', style: TextStyle(fontSize: 16)),
          const SizedBox(width: 4),
          Text(_rating > 0 ? _rating.toStringAsFixed(1) : '—',
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ]),
        Text('$_totalTrips trips',
            style: TextStyle(color: cs.textSecondary, fontSize: 10)),
      ]),
    );
  }

  Widget _buildVehicleCard() {
    final cs = Theme.of(context).colorScheme;
    final icon = _vehicleType == 'car'
        ? '🚗'
        : _vehicleType == 'bike'
            ? '🏍'
            : '🛺';
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cs.border, width: 0.5),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('Vehicle',
            style: TextStyle(color: cs.textSecondary, fontSize: 11)),
        const SizedBox(height: 6),
        Row(children: [
          Text(icon, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 6),
          Expanded(
              child: Text(_vehiclePlate,
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.bold),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis)),
        ]),
        Text(_vehicleType.toUpperCase(),
            style: TextStyle(color: cs.textSecondary, fontSize: 10)),
      ]),
    );
  }

  Widget _buildIncoming() {
    if (!_isOnline) {
      return _fallback(Icons.wifi_off_rounded,
          'You are offline.\nTap GO ONLINE to start accepting rides.');
    }
    if (_isVehicleFull) {
      return _fallback(Icons.airline_seat_recline_normal,
          'Vehicle Full mode is ON.\nTap SEATS AVAILABLE to receive requests.');
    }
    if (_connecting) {
      return const Center(
          child: Padding(
        padding: EdgeInsets.symmetric(vertical: 24),
        child: CircularProgressIndicator(color: AppTheme.primary),
      ));
    }
    if (_streamError) {
      return _fallback(Icons.wifi_off, 'Connection error. Check internet.');
    }
    if (_incoming.isEmpty) {
      return _fallback(Icons.radar, 'No incoming requests right now.');
    }
    return Column(
      children: _incoming
          .map((r) => _RideCard(ride: r, onAccept: () => _acceptRide(r)))
          .toList(),
    );
  }

  Widget _fallback(IconData icon, String msg) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: cs.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.border, width: 0.5),
      ),
      child: Column(children: [
        Icon(icon, color: cs.primary, size: 36),
        const SizedBox(height: 10),
        Text(msg,
            textAlign: TextAlign.center,
            style: TextStyle(color: cs.textSecondary, fontSize: 13)),
      ]),
    );
  }

  Widget _buildBottomNav() {
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        border: Border(top: BorderSide(color: cs.border, width: 0.5)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _NavItem(
              icon: Icons.home_rounded,
              label: 'Home',
              selected: _tab == 0,
              onTap: () => setState(() => _tab = 0)),
          _NavItem(
              icon: Icons.bar_chart_rounded,
              label: 'Earnings',
              selected: _tab == 1,
              onTap: () => setState(() => _tab = 1)),
          _NavItem(
              icon: Icons.history_rounded,
              label: 'History',
              selected: _tab == 2,
              onTap: () => setState(() => _tab = 2)),
          _NavItem(
              icon: Icons.help_outline_rounded,
              label: 'Support',
              selected: _tab == 3,
              onTap: () => setState(() => _tab = 3)),
        ],
      ),
    );
  }
}

// ─── WIDGETS ──────────────────────────────────────────────────

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _NavItem(
      {required this.icon,
      required this.label,
      required this.selected,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          decoration: BoxDecoration(
            color: selected
                ? cs.primary.withValues(alpha: 0.15)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon,
              color: selected ? cs.primary : cs.textSecondary, size: 22),
        ),
        const SizedBox(height: 2),
        Text(label,
            style: TextStyle(
              color: selected ? cs.primary : cs.textSecondary,
              fontSize: 10,
              fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
            )),
      ]),
    );
  }
}

class _QuickCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sub;
  final VoidCallback onTap;
  const _QuickCard(
      {required this.icon,
      required this.label,
      required this.sub,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cs.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: cs.border, width: 0.5),
        ),
        child: Row(children: [
          Icon(icon, color: cs.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w600)),
                Text(sub,
                    style: TextStyle(color: cs.textSecondary, fontSize: 10)),
              ])),
          Icon(Icons.chevron_right, color: cs.textSecondary, size: 16),
        ]),
      ),
    );
  }
}

class _RideCard extends StatelessWidget {
  final RideModel ride;
  final VoidCallback onAccept;
  const _RideCard({required this.ride, required this.onAccept});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final pickup = ride.pickupLocation.split('|')[0];
    final dest = ride.destination.split('|')[0];
    final icon = ride.rideType == RideType.car
        ? '🚗'
        : ride.rideType == RideType.bike
            ? '🏍'
            : '🛺';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.primary.withValues(alpha: 0.3)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Row(children: [
            Text(icon, style: const TextStyle(fontSize: 18)),
            const SizedBox(width: 8),
            Text(ride.rideType.name.toUpperCase(),
                style: TextStyle(
                    color: cs.primary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12)),
          ]),
          Text('₦${ride.fare.toStringAsFixed(0)}',
              style:
                  const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Icon(Icons.circle, color: cs.primary, size: 9),
          const SizedBox(width: 8),
          Expanded(
              child: Text(pickup,
                  style: const TextStyle(fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis)),
        ]),
        Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Container(width: 1, height: 12, color: cs.border)),
        Row(children: [
          Icon(Icons.square_rounded, color: cs.appAccent, size: 9),
          const SizedBox(width: 8),
          Expanded(
              child: Text(dest,
                  style: const TextStyle(fontSize: 13),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis)),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(
              child: ElevatedButton(
            onPressed: onAccept,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accent,
              padding: const EdgeInsets.symmetric(vertical: 12),
              minimumSize: Size.zero,
            ),
            child: const Text('Accept',
                style: TextStyle(
                    color: Colors.black, fontWeight: FontWeight.bold)),
          )),
          const SizedBox(width: 10),
          Expanded(
              child: OutlinedButton(
            onPressed: () {},
            style: OutlinedButton.styleFrom(
              side: BorderSide(color: cs.border),
              padding: const EdgeInsets.symmetric(vertical: 12),
              minimumSize: Size.zero,
            ),
            child: Text('Decline', style: TextStyle(color: cs.textSecondary)),
          )),
        ]),
      ]),
    );
  }
}

class _RecentTile extends StatelessWidget {
  final RideModel ride;
  const _RecentTile({required this.ride});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final dest = ride.destination.split('|')[0];
    final earning = ride.fare * (1 - AppConstants.commissionPercent);
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: cs.card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: cs.border, width: 0.5),
      ),
      child: Row(children: [
        Icon(Icons.check_circle_outline, color: cs.appAccent, size: 18),
        const SizedBox(width: 10),
        Expanded(
            child: Text(dest,
                style: const TextStyle(fontSize: 13),
                maxLines: 1,
                overflow: TextOverflow.ellipsis)),
        Text('₦${earning.toStringAsFixed(0)}',
            style: TextStyle(
                color: cs.appAccent,
                fontWeight: FontWeight.bold,
                fontSize: 13)),
      ]),
    );
  }
}
