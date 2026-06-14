import 'dart:ui';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../services/location_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import '../../widgets/skeletons.dart';
import '../extra_screens.dart';
import '../services_screen.dart';
import '../settings_screen.dart';
import '../trips_screen.dart';
import 'location_search_screen.dart';
import 'vehicle_selection_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;
  bool _isLoading = true;
  bool _isNameLoading = true;
  String _customerName = 'Rider';

  final _locationService = LocationService();
  Position? _currentPosition;
  String? _pickupLocation;
  double? _pickupLat;
  double? _pickupLng;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    await Future.wait([
      _getCurrentLocation(),
      _loadCustomerName(),
      Future.delayed(const Duration(milliseconds: 800)),
    ]);
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _loadCustomerName() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) {
        if (mounted) setState(() => _isNameLoading = false);
        return;
      }
      final doc =
          await FirebaseFirestore.instance.collection('users').doc(uid).get();
      final name = (doc.data()?['name'] as String?)?.trim();
      if (!mounted) return;
      setState(() {
        _customerName = name == null || name.isEmpty ? 'Rider' : name;
        _isNameLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _customerName = 'Rider';
        _isNameLoading = false;
      });
    }
  }

  Future<void> _getCurrentLocation() async {
    final position = await _locationService.getCurrentLocation();
    if (position != null && mounted) {
      setState(() {
        _currentPosition = position;
        _pickupLat ??= position.latitude;
        _pickupLng ??= position.longitude;
        _pickupLocation ??= 'Current location';
      });
    }
  }

  Future<void> _openLocationSearch() async {
    if (_currentPosition == null) await _getCurrentLocation();
    if (!mounted) return;
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LocationSearchScreen(
          title: 'Where to?',
          pickupLat: _pickupLat,
          pickupLng: _pickupLng,
          pickupLocation: _pickupLocation ?? 'Current location',
        ),
      ),
    );
    if (result != null && mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => VehicleSelectionScreen(
            pickupLocation: result['pickupLocation'] as String,
            pickupLat: result['pickupLat'] as double,
            pickupLng: result['pickupLng'] as double,
            destination: result['destination'] as String,
            destLat: result['destLat'] as double,
            destLng: result['destLng'] as double,
            scheduledTime: result['scheduledTime'] as DateTime?,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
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
                child: Column(
                  children: [
                    Expanded(child: _buildCurrentTab()),
                    _buildBottomNav(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentTab() {
    switch (_selectedTab) {
      case 1:
        return const ServicesScreen();
      case 2:
        return const TripsScreen();
      case 3:
        return const SettingsScreen();
      default:
        return _buildHomeTab();
    }
  }

  Widget _buildHomeTab() {
    if (_isLoading) return const HomeScreenSkeleton();
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          _buildSearchBar(),
          _buildServiceTabs(),
          _buildPromoBanner(),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  GlassTheme get _glass => Theme.of(context).extension<GlassTheme>()!;
  Color get _primaryText => Theme.of(context).colorScheme.onSurface;
  Color get _accent => Theme.of(context).colorScheme.primary;

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Good afternoon',
                  style: GoogleFonts.plusJakartaSans(
                      color: _glass.textSecondary, fontSize: 13),
                ),
                const SizedBox(height: 2),
                if (_isNameLoading)
                  const SkeletonBox(width: 120, height: 22, borderRadius: 8)
                else
                  Text(
                    _customerName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                        color: _primaryText,
                        fontSize: 22,
                        fontWeight: FontWeight.w800),
                  ),
              ],
            ),
          ),
          CircleAvatar(
            radius: 21,
            backgroundColor: _accent,
            child: Text(
              _customerName.isNotEmpty ? _customerName[0].toUpperCase() : 'R',
              style: GoogleFonts.plusJakartaSans(
                  color: Colors.black, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return GestureDetector(
      onTap: _openLocationSearch,
      child: GlassCard(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        borderRadius: 50,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        child: Row(
          children: [
            Icon(Icons.search, color: _glass.textSecondary, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Where to?',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                    color: _glass.textSecondary,
                    fontSize: 16,
                    fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildServiceTabs() {
    const tabs = ['Ride', 'Food', 'Package', 'Grocery'];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: List.generate(tabs.length, (index) {
          final selected = index == 0;
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: GestureDetector(
              onTap: () {
                if (index == 0) {
                  _openLocationSearch();
                } else if (index == 1) {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const FoodScreen()));
                } else if (index == 2) {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const PackageScreen()));
                } else if (index == 3) {
                  Navigator.push(context,
                      MaterialPageRoute(builder: (_) => const GroceryScreen()));
                }
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                decoration: BoxDecoration(
                  color: selected ? _accent : _glass.glassColor,
                  borderRadius: BorderRadius.circular(50),
                  border:
                      selected ? null : Border.all(color: _glass.glassBorder),
                ),
                child: Text(
                  tabs[index],
                  style: GoogleFonts.plusJakartaSans(
                    color: selected ? Colors.black : _primaryText,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildPromoBanner() {
    return GlassCard(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      borderRadius: 22,
      padding: const EdgeInsets.all(18),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            top: -36,
            right: -30,
            child: ImageFiltered(
              imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                    color: _accent.withValues(alpha: 0.15),
                    shape: BoxShape.circle),
              ),
            ),
          ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Icon(Icons.directions_car_rounded, size: 64, color: _accent),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 72),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                      color: _accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(50)),
                  child: Text('LIMITED OFFER',
                      style: GoogleFonts.plusJakartaSans(
                          color: _accent,
                          fontSize: 10,
                          fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 8),
                Text('Book a ride\nin seconds',
                    style: GoogleFonts.plusJakartaSans(
                        color: _primaryText,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.08)),
                const SizedBox(height: 4),
                Text('Premium pickups with upfront pricing and nearby drivers.',
                    style: GoogleFonts.plusJakartaSans(
                        color: _glass.textSecondary,
                        fontSize: 12,
                        height: 1.35)),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: _openLocationSearch,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
                    decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(50)),
                    child: Text('Book now',
                        style: GoogleFonts.plusJakartaSans(
                            color: Colors.black,
                            fontSize: 12,
                            fontWeight: FontWeight.w800)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    final tabs = [
      (Icons.home_rounded, 'Home'),
      (Icons.bolt_rounded, 'Services'),
      (Icons.receipt_long_rounded, 'Activity'),
      (Icons.settings_rounded, 'Settings'),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Container(
        decoration: BoxDecoration(
          color: _glass.navBackground,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: _glass.glassBorder),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: 0.25),
                blurRadius: 30,
                offset: const Offset(0, -4)),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
            child: Row(
              children: List.generate(tabs.length, (index) {
                final selected = index == _selectedTab;
                final activeIconColor =
                    Theme.of(context).brightness == Brightness.dark
                        ? Colors.white
                        : Colors.black;
                return Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => setState(() => _selectedTab = index),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color:
                              selected ? _glass.glassHover : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(tabs[index].$1,
                                size: 22,
                                color: selected
                                    ? activeIconColor
                                    : _glass.textSecondary),
                            const SizedBox(height: 4),
                            Text(tabs[index].$2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.plusJakartaSans(
                                    color: selected
                                        ? _accent
                                        : _glass.textSecondary,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800)),
                            const SizedBox(height: 4),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                  color:
                                      selected ? _accent : Colors.transparent,
                                  shape: BoxShape.circle),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}

class _AmbientBackground extends StatelessWidget {
  const _AmbientBackground();
  @override
  Widget build(BuildContext context) => Stack(children: [
        Positioned(
            top: -80,
            left: -80,
            child: _BlurCircle(
                size: 200, color: AppTheme.amber.withValues(alpha: 0.08))),
        const Positioned(
            bottom: 100,
            right: -60,
            child: _BlurCircle(size: 160, color: Color(0x147B5EA7))),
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
