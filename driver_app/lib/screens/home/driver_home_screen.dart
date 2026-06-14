import 'dart:async';
import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared/shared.dart' hide AppTheme;
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/driver_ride_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/skeletons.dart';
import '../earnings/earnings_screen.dart';
import '../history/trip_history_screen.dart';
import '../settings_screen.dart';
import '../trip/active_trip_screen.dart';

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
  bool _isOnline = false;
  bool _togglingOnline = false;
  bool _isVehicleFull = false;
  bool _isUnderReview = false;
  String _driverName = 'Driver';
  double _rating = 0;
  int _totalTrips = 0;
  double _todayEarnings = 0;
  int _todayTrips = 0;
  String _vehiclePlate = '-';
  String _vehicleType = 'car';
  String _verificationStatus = 'verified';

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
    super.dispose();
  }

  Future<void> _init() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      if (mounted) setState(() => _connecting = false);
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    _isOnline = prefs.getBool('driver_is_online') ?? false;
    await Future.wait([
      _loadProfile(user.uid),
      _loadTodayEarnings(user.uid),
      _loadRecent(),
    ]);
    if (_isOnline) {
      _startOnlineListeners(user.uid);
      final incoming = await _rideService.getIncomingRides(vehicleType: _vehicleType);
      if (mounted) setState(() => _incoming = incoming);
    }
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
        _vehiclePlate = d['vehicle_plate'] ?? '-';
        _vehicleType = d['vehicle_type'] ?? 'car';
        _isVehicleFull = d['is_vehicle_full'] ?? false;
        _isUnderReview = d['status'] == 'under_review';
        _verificationStatus =
            (d['verification_status'] ?? d['status'] ?? 'verified').toString();
      });
    } catch (e, s) {
      await LoggerService.error('DriverHome', 'load_profile_failed',
          userId: uid, errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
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
          userId: uid, errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      if (mounted) {
        setState(() {
          _todayTrips = 0;
          _todayEarnings = 0;
        });
      }
    }
  }

  Future<void> _loadRecent() async {
    try {
      final trips = await _rideService.getCompletedRides();
      if (mounted) setState(() => _recent = trips.take(3).toList());
    } catch (e, s) {
      await LoggerService.error('DriverHome', 'load_recent_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
    }
  }

  Future<void> _refreshHome() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    final results = await Future.wait([
      _loadProfile(uid),
      _loadTodayEarnings(uid),
      _loadRecent(),
      _rideService.getIncomingRides(vehicleType: _vehicleType),
    ]);
    if (!mounted) return;
    setState(() => _incoming = results.last as List<RideModel>);
  }

  void _startOnlineListeners(String uid) {
    _locationSub?.cancel();
    _ridesSub?.cancel();
    _locationSub = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high, distanceFilter: 20),
    ).listen((pos) async {
      final now = DateTime.now();
      if (_lastLocationUpdate != null &&
          now.difference(_lastLocationUpdate!).inSeconds < 10) {
        return;
      }
      _lastLocationUpdate = now;
      try {
        await FirebaseFirestore.instance.collection('drivers').doc(uid).update({
          'lat': pos.latitude,
          'lng': pos.longitude,
          'updatedAt': now.toIso8601String(),
        });
      } catch (_) {}
    });
    _ridesSub = _rideService.incomingRidesStream(vehicleType: _vehicleType).listen((rides) {
      if (mounted) {
        final hadNone = _incoming.isEmpty;
        final newIds = rides.map((r) => r.id).toSet();
        final oldIds = _incoming.map((r) => r.id).toSet();
        final hasNew = rides.isNotEmpty && (hadNone || newIds.difference(oldIds).isNotEmpty);
        setState(() {
          _incoming = rides;
          _streamError = false;
        });
        if (hasNew) _showRidePopup(rides.first);
      }
    }, onError: (_) {
      if (mounted) setState(() => _streamError = true);
    });
  }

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
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null) _startOnlineListeners(uid);
        final incoming = await _rideService.getIncomingRides(vehicleType: _vehicleType);
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('driver_is_online', true);
        if (mounted) {
          setState(() {
            _isOnline = true;
            _incoming = incoming;
          });
        }
      } else {
        await _rideService.setOnlineStatus(false);
        _ridesSub?.cancel();
        _locationSub?.cancel();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('driver_is_online', false);
        if (mounted) {
          setState(() {
            _isOnline = false;
            _incoming = [];
          });
        }
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not update online status')));
      }
    } finally {
      if (mounted) setState(() => _togglingOnline = false);
    }
  }

  Future<void> _acceptRide(RideModel ride) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    try {
      final db = FirebaseFirestore.instance;
      final batch = db.batch();
      batch.update(db.collection('rides').doc(ride.id), {
        'status': RideStatus.accepted.name,
        'driver_id': uid,
        'accepted_at': DateTime.now().toIso8601String(),
      });
      batch.update(db.collection('drivers').doc(uid), {
        'is_available': false,
      });
      await batch.commit();
    } catch (_) {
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
                passengerPhone: '+2348012345678')));
  }

  void _declineRide(RideModel ride) {
    // Just dismiss — ride stays 'requested' for other drivers
    if (Navigator.canPop(context)) Navigator.pop(context);
  }

  void _showRidePopup(RideModel ride) {
    if (!mounted) return;
    showModalBottomSheet(
      context: context,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _RideRequestPopup(
        ride: ride,
        onAccept: () {
          Navigator.pop(ctx);
          _acceptRide(ride);
        },
        onDecline: () {
          Navigator.pop(ctx);
          _declineRide(ride);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) async {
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
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
          systemNavigationBarColor: Theme.of(context).scaffoldBackgroundColor,
          systemNavigationBarIconBrightness:
              isDark ? Brightness.light : Brightness.dark,
        ),
        child: Scaffold(
          body: Stack(
            children: [
              if (isDark) const _AmbientBackground(),
              SafeArea(
                  child: Column(children: [
                Expanded(child: _buildTab()),
                _buildBottomNav()
              ])),
            ],
          ),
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
        return const SettingsScreen();
      default:
        return _buildHome();
    }
  }

  Widget _buildHome() {
    if (_connecting) {
      return const DriverHomeScreenSkeleton();
    }
    return RefreshIndicator(
      color: AppTheme.green,
      onRefresh: _refreshHome,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 18),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              _buildHeader(),
              _buildEarningsHero(),
              _buildIncomingSection(),
              _buildQuickStats(),
              _buildPeakHours(),
              _buildVehicleInfo(),
              if (_recent.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                  child: Text('Recent Trips',
                      style: GoogleFonts.plusJakartaSans(
                          fontSize: 16, fontWeight: FontWeight.w800)),
                ),
                ..._recent.map((r) => _RecentTile(ride: r)),
              ],
            ]),
          ),
        ),
      ),
    );
  }

  GlassTheme get _glass => Theme.of(context).extension<GlassTheme>()!;
  Color get _text => Theme.of(context).colorScheme.onSurface;
  Color get _green => Theme.of(context).colorScheme.primary;

  Widget _buildHeader() {
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 17
            ? 'Good afternoon'
            : 'Good evening';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
      child: Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('$greeting 👋',
              style: GoogleFonts.plusJakartaSans(
                  color: _glass.textSecondary, fontSize: 13)),
          const SizedBox(height: 2),
          Text(_driverName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.plusJakartaSans(
                  color: _text, fontSize: 22, fontWeight: FontWeight.w800)),
        ])),
        _buildOnlineToggle(),
        const SizedBox(width: 12),
        CircleAvatar(
            radius: 21,
            backgroundColor: _green,
            child: Text(
                _driverName.isNotEmpty ? _driverName[0].toUpperCase() : 'D',
                style: GoogleFonts.plusJakartaSans(
                    color: Colors.white, fontWeight: FontWeight.w800))),
      ]),
    );
  }

  Widget _buildOnlineToggle() {
    final online = _isOnline && !_isUnderReview;
    final color = online ? _green : AppTheme.danger;
    return GestureDetector(
      onTap: _isUnderReview || _togglingOnline ? null : _toggleOnline,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: color.withValues(alpha: online ? 0.15 : 0.10),
          borderRadius: BorderRadius.circular(50),
          border:
              Border.all(color: color.withValues(alpha: online ? 0.40 : 0.30)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                  boxShadow: online
                      ? [
                          BoxShadow(
                              color: color.withValues(alpha: 0.55),
                              blurRadius: 10)
                        ]
                      : null)),
          const SizedBox(width: 7),
          Text(online ? 'ONLINE' : 'OFFLINE',
              style: GoogleFonts.plusJakartaSans(
                  color: color, fontSize: 12, fontWeight: FontWeight.w800)),
        ]),
      ),
    );
  }

  Widget _buildEarningsHero() {
    final canWithdraw = _todayEarnings >= 1000;
    return GlassCard(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      borderRadius: 24,
      padding: const EdgeInsets.all(24),
      child: Stack(children: [
        Positioned(
            top: -30,
            right: -22,
            child: ImageFiltered(
                imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                child: Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                        color: _green.withValues(alpha: 0.12),
                        shape: BoxShape.circle)))),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text("Today's Earnings",
              style: GoogleFonts.plusJakartaSans(
                  color: _glass.textSecondary, fontSize: 13)),
          const SizedBox(height: 4),
          Text('₦${_todayEarnings.toStringAsFixed(2)}',
              style: GoogleFonts.plusJakartaSans(
                  color: _green, fontSize: 42, fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Row(children: [
            _StatPill(text: '🚗 $_todayTrips trips'),
            const SizedBox(width: 8),
            _StatPill(text: '⭐ ${_rating.toStringAsFixed(1)} rating'),
          ]),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
                child: OutlinedButton(
                    onPressed: () => setState(() => _tab = 1),
                    style: OutlinedButton.styleFrom(
                        foregroundColor: _green,
                        side: BorderSide(color: _green),
                        shape: const StadiumBorder()),
                    child: Text('View Earnings',
                        style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w800)))),
            const SizedBox(width: 10),
            Expanded(
                child: ElevatedButton(
                    onPressed:
                        canWithdraw ? () => setState(() => _tab = 1) : null,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: canWithdraw
                            ? _green
                            : _glass.textSecondary.withValues(alpha: 0.25),
                        foregroundColor: Colors.black,
                        shape: const StadiumBorder()),
                    child: Text('Withdraw',
                        style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w800)))),
          ]),
        ]),
      ]),
    );
  }

  Widget _buildIncomingSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
              child: Text('Incoming Requests',
                  style: GoogleFonts.plusJakartaSans(
                      color: _text,
                      fontSize: 16,
                      fontWeight: FontWeight.w800))),
          if (_isOnline)
            Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                    color: _green,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                          color: _green.withValues(alpha: 0.5), blurRadius: 10)
                    ])),
        ]),
        const SizedBox(height: 10),
        _buildIncoming(),
      ]),
    );
  }

  Widget _buildIncoming() {
    if (!_isOnline) {
      return _offlineCard();
    }
    if (_isVehicleFull) {
      return _messageCard(Icons.airline_seat_recline_normal, 'Vehicle full',
          'Set seats available to receive requests', AppTheme.amber);
    }
    if (_connecting) {
      return _onlineWaitingCard();
    }
    if (_streamError) {
      return _messageCard(Icons.wifi_off_rounded, 'Connection error',
          'Check internet and try again', AppTheme.danger);
    }
    if (_incoming.isEmpty) {
      return _onlineWaitingCard();
    }
    return Column(
        children: _incoming
            .map((r) => _RideCard(ride: r, onAccept: () => _acceptRide(r)))
            .toList());
  }

  Widget _offlineCard() => GlassCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(20),
      child: Center(
          child: Column(children: [
        Icon(Icons.power_settings_new,
            size: 48, color: AppTheme.danger.withValues(alpha: 0.5)),
        const SizedBox(height: 12),
        Text("You're offline",
            style: GoogleFonts.plusJakartaSans(
                color: _text, fontSize: 16, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text('Go online to receive trip requests',
            textAlign: TextAlign.center,
            style: GoogleFonts.plusJakartaSans(
                color: _glass.textSecondary, fontSize: 13)),
      ])));

  Widget _onlineWaitingCard() => GlassCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(20),
      child: Center(
          child: Column(children: [
        SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(color: _green, strokeWidth: 2)),
        const SizedBox(height: 16),
        Text('Looking for trips nearby...',
            style: GoogleFonts.plusJakartaSans(
                color: _text, fontSize: 14, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('Abuja • ${_vehicleType.toUpperCase()}',
            style: GoogleFonts.plusJakartaSans(
                color: _glass.textSecondary, fontSize: 12)),
      ])));

  Widget _messageCard(
          IconData icon, String title, String subtitle, Color color) =>
      GlassCard(
          borderRadius: 20,
          padding: const EdgeInsets.all(20),
          child: Center(
              child: Column(children: [
            Icon(icon, color: color, size: 40),
            const SizedBox(height: 10),
            Text(title,
                style: GoogleFonts.plusJakartaSans(
                    color: _text, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(subtitle,
                style: GoogleFonts.plusJakartaSans(
                    color: _glass.textSecondary, fontSize: 13)),
          ])));

  Widget _buildQuickStats() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(children: [
        Expanded(
            child: _StatCard(
                icon: Icons.calendar_view_week,
                value: '$_todayTrips',
                label: 'This Week')),
        const SizedBox(width: 10),
        Expanded(
            child: _StatCard(
                icon: Icons.calendar_month,
                value: '$_totalTrips',
                label: 'This Month')),
        const SizedBox(width: 10),
        Expanded(
            child: _StatCard(
                icon: Icons.all_inclusive,
                value: '$_totalTrips',
                label: 'All Time')),
      ]),
    );
  }

  Widget _buildPeakHours() {
    const times = ['7-9 AM', '12-2 PM', '5-7 PM', '8-10 PM'];
    return GlassCard(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.trending_up, color: _green, size: 22),
          const SizedBox(width: 8),
          Expanded(
              child: Text('Peak Hours',
                  style: GoogleFonts.plusJakartaSans(
                      color: _text,
                      fontSize: 14,
                      fontWeight: FontWeight.w800))),
          Text('View all',
              style: GoogleFonts.plusJakartaSans(
                  color: AppTheme.amber,
                  fontSize: 13,
                  fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 10),
        SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
                children: times.map((time) {
              final peak = time == '5-7 PM' || time == '8-10 PM';
              return GlassCard(
                  margin: const EdgeInsets.only(right: 8),
                  borderRadius: 50,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  borderColor: peak ? _green : null,
                  child: Text(time,
                      style: GoogleFonts.plusJakartaSans(
                          color: peak ? _green : _text,
                          fontSize: 12,
                          fontWeight: FontWeight.w700)));
            }).toList())),
      ]),
    );
  }

  Widget _buildVehicleInfo() {
    final verified = _verificationStatus == 'approved' ||
        _verificationStatus == 'verified' ||
        !_isUnderReview;
    return GlassCard(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      borderRadius: 20,
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(Icons.directions_car_rounded, color: _green, size: 22),
          const SizedBox(width: 8),
          Text('My Vehicle',
              style: GoogleFonts.plusJakartaSans(
                  color: _text, fontSize: 14, fontWeight: FontWeight.w800))
        ]),
        const SizedBox(height: 12),
        Row(children: [
          _Badge(label: _vehicleType.toUpperCase(), color: _green),
          const SizedBox(width: 10),
          Expanded(
              child: Text(_vehiclePlate,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                      color: _text,
                      fontSize: 16,
                      fontWeight: FontWeight.w800))),
          _Badge(
              label: verified ? 'VERIFIED' : 'PENDING',
              color: verified ? _green : AppTheme.amber),
        ]),
      ]),
    );
  }

  Widget _buildBottomNav() {
    final tabs = [
      (Icons.home_rounded, 'Home'),
      (Icons.account_balance_wallet_rounded, 'Earnings'),
      (Icons.history_rounded, 'History'),
      (Icons.settings_rounded, 'Settings'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Container(
            decoration: BoxDecoration(
                color: _glass.navBackground,
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: _glass.glassBorder),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.25),
                      blurRadius: 30,
                      offset: const Offset(0, -4))
                ]),
            child: Row(
                children: List.generate(tabs.length, (index) {
              final selected = _tab == index;
              return Expanded(
                  child: GestureDetector(
                      onTap: () => setState(() => _tab = index),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          decoration: BoxDecoration(
                              color: selected
                                  ? _glass.glassHover
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(16)),
                          child:
                              Column(mainAxisSize: MainAxisSize.min, children: [
                            Icon(tabs[index].$1,
                                color: selected ? _text : _glass.textSecondary,
                                size: 22),
                            const SizedBox(height: 4),
                            Text(tabs[index].$2,
                                style: GoogleFonts.plusJakartaSans(
                                    color: selected
                                        ? _green
                                        : _glass.textSecondary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Container(
                                width: 4,
                                height: 4,
                                decoration: BoxDecoration(
                                    color: selected
                                        ? AppTheme.amber
                                        : Colors.transparent,
                                    shape: BoxShape.circle)),
                          ]),
                        ),
                      )));
            })),
          ),
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  final String text;
  const _StatPill({required this.text});

  @override
  Widget build(BuildContext context) => GlassCard(
      borderRadius: 50,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      child: Text(text,
          style: GoogleFonts.plusJakartaSans(
              fontSize: 12, fontWeight: FontWeight.w700)));
}

class _Badge extends StatelessWidget {
  final String label;
  final Color color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(50),
          border: Border.all(color: color.withValues(alpha: 0.35))),
      child: Text(label,
          style: GoogleFonts.plusJakartaSans(
              color: color, fontSize: 10, fontWeight: FontWeight.w800)));
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  const _StatCard(
      {required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final green = Theme.of(context).colorScheme.primary;
    final text = Theme.of(context).colorScheme.onSurface;
    return GlassCard(
        height: 90,
        borderRadius: 16,
        padding: const EdgeInsets.all(10),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(icon, color: green, size: 22),
          const SizedBox(height: 6),
          Text(value,
              style: GoogleFonts.plusJakartaSans(
                  color: text, fontSize: 18, fontWeight: FontWeight.w800)),
          Text(label,
              style: GoogleFonts.plusJakartaSans(
                  color: glass.textSecondary, fontSize: 10)),
        ]));
  }
}

class _RideCard extends StatelessWidget {
  final RideModel ride;
  final VoidCallback onAccept;
  const _RideCard({required this.ride, required this.onAccept});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final green = Theme.of(context).colorScheme.primary;
    final pickup = ride.pickupLocation.split('|')[0];
    final dest = ride.destination.split('|')[0];
    return GlassCard(
        margin: const EdgeInsets.only(bottom: 12),
        borderRadius: 20,
        padding: const EdgeInsets.all(16),
        borderColor: green.withValues(alpha: 0.35),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            _Badge(label: ride.rideType.name.toUpperCase(), color: green),
            const Spacer(),
            Text('₦${ride.fare.toStringAsFixed(0)}',
                style: GoogleFonts.plusJakartaSans(
                    color: green, fontSize: 22, fontWeight: FontWeight.w800)),
          ]),
          const SizedBox(height: 12),
          _RouteRow(color: green, text: pickup),
          Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Container(width: 1, height: 14, color: glass.glassBorder)),
          _RouteRow(color: glass.textSecondary, text: dest),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(
                child: OutlinedButton(
                    onPressed: () {},
                    style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.danger,
                        side: const BorderSide(color: AppTheme.danger),
                        shape: const StadiumBorder()),
                    child: Text('Decline',
                        style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w800)))),
            const SizedBox(width: 12),
            Expanded(
                child: ElevatedButton(
                    onPressed: onAccept,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: green,
                        foregroundColor: Colors.black,
                        minimumSize: const Size.fromHeight(48),
                        shape: const StadiumBorder()),
                    child: Text('Accept',
                        style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w800)))),
          ]),
        ]));
  }
}

class _RouteRow extends StatelessWidget {
  final Color color;
  final String text;
  const _RouteRow({required this.color, required this.text});

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 10),
        Expanded(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w700))),
      ]);
}

class _RecentTile extends StatelessWidget {
  final RideModel ride;
  const _RecentTile({required this.ride});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final green = Theme.of(context).colorScheme.primary;
    final dest = ride.destination.split('|')[0];
    final earning = ride.fare * (1 - AppConstants.commissionPercent);
    return GlassCard(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 8),
        borderRadius: 16,
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          Icon(Icons.check_circle_outline, color: green, size: 18),
          const SizedBox(width: 10),
          Expanded(
              child: Text(dest,
                  style: GoogleFonts.plusJakartaSans(
                      fontSize: 13, fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis)),
          Text('₦${earning.toStringAsFixed(0)}',
              style: GoogleFonts.plusJakartaSans(
                  color: green, fontWeight: FontWeight.w800, fontSize: 13)),
          Icon(Icons.chevron_right, color: glass.textSecondary, size: 16),
        ]));
  }
}

class _AmbientBackground extends StatelessWidget {
  const _AmbientBackground();

  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned(
            top: -90,
            left: -80,
            child: _BlurCircle(
                size: 220, color: AppTheme.green.withValues(alpha: 0.08))),
        const Positioned(
            bottom: 100,
            right: -70,
            child: _BlurCircle(size: 180, color: Color(0x147B5EA7))),
      ]);
}

class _BlurCircle extends StatelessWidget {
  final double size;
  final Color color;
  const _BlurCircle({required this.size, required this.color});

  @override
  Widget build(BuildContext context) => ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
      child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle)));
}

// ─── RIDE REQUEST POPUP ──────────────────────────────────────
class _RideRequestPopup extends StatefulWidget {
  final RideModel ride;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  const _RideRequestPopup(
      {required this.ride, required this.onAccept, required this.onDecline});

  @override
  State<_RideRequestPopup> createState() => _RideRequestPopupState();
}

class _RideRequestPopupState extends State<_RideRequestPopup> {
  static const _totalSeconds = 15;
  int _remaining = _totalSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _remaining--);
      if (_remaining <= 0) {
        t.cancel();
        if (mounted) widget.onDecline();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const bg = Color(0xFF080D0F);
    const green = Color(0xFF00D46A);
    final pickup = widget.ride.pickupLocation.split('|')[0];
    final dest = widget.ride.destination.split('|')[0];
    final progress = _remaining / _totalSeconds;

    return Container(
      decoration: const BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
                color: Colors.white24, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 16),
        Row(children: [
          Expanded(
            child: Text('New Trip Request',
                style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800)),
          ),
          SizedBox(
            width: 44,
            height: 44,
            child: Stack(alignment: Alignment.center, children: [
              CircularProgressIndicator(
                  value: progress,
                  color: green,
                  backgroundColor: Colors.white12,
                  strokeWidth: 3),
              Text('$_remaining',
                  style: GoogleFonts.plusJakartaSans(
                      color: green, fontSize: 13, fontWeight: FontWeight.w800)),
            ]),
          ),
        ]),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: green.withValues(alpha: 0.3))),
          child: Column(children: [
            Row(children: [
              Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: green.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(50),
                      border:
                          Border.all(color: green.withValues(alpha: 0.4))),
                  child: Text(widget.ride.rideType.name.toUpperCase(),
                      style: GoogleFonts.plusJakartaSans(
                          color: green,
                          fontSize: 11,
                          fontWeight: FontWeight.w800))),
              const Spacer(),
              Text('₦${widget.ride.fare.toStringAsFixed(0)}',
                  style: GoogleFonts.plusJakartaSans(
                      color: green,
                      fontSize: 26,
                      fontWeight: FontWeight.w800)),
            ]),
            const SizedBox(height: 14),
            _PopupRoute(color: green, text: pickup),
            Padding(
                padding: const EdgeInsets.only(left: 4),
                child:
                    Container(width: 1, height: 14, color: Colors.white24)),
            _PopupRoute(color: Colors.white54, text: dest),
          ]),
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: widget.onAccept,
            style: ElevatedButton.styleFrom(
                backgroundColor: green,
                foregroundColor: Colors.black,
                shape: const StadiumBorder()),
            child: Text('Accept',
                style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800, fontSize: 16)),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: TextButton(
            onPressed: widget.onDecline,
            child: Text('Decline',
                style: GoogleFonts.plusJakartaSans(
                    color: Colors.white54, fontWeight: FontWeight.w600)),
          ),
        ),
      ]),
    );
  }
}

class _PopupRoute extends StatelessWidget {
  final Color color;
  final String text;
  const _PopupRoute({required this.color, required this.text});

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
        const SizedBox(width: 10),
        Expanded(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w600))),
      ]);
}
