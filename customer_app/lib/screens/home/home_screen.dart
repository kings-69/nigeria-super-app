import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared/shared.dart' hide AppTheme;
import '../../services/location_service.dart';
import '../../services/pricing_service.dart';
import '../../theme/app_theme.dart';
import '../../widgets/glass_card.dart';
import '../extra_screens.dart';
import '../ride/ride_request_screen.dart';
import '../services_screen.dart';
import '../settings_screen.dart';
import '../trips_screen.dart';
import 'location_search_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;
  int _selectedServiceTab = 0;
  int _selectedVehicle = 0;

  final _locationService = LocationService();
  final _pricingService = PricingService();
  Position? _currentPosition;

  String? _pickupLocation;
  double? _pickupLat;
  double? _pickupLng;
  String? _destination;
  double? _destLat;
  double? _destLng;

  double? _distance;
  double? _estimatedFare;

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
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
      _calculateFare();
    }
  }

  RideType get _selectedRideType => _selectedVehicle == 0
      ? RideType.car
      : _selectedVehicle == 1
          ? RideType.bike
          : RideType.keke;

  void _calculateFare() {
    if (_pickupLat != null &&
        _pickupLng != null &&
        _destLat != null &&
        _destLng != null) {
      final distance = _pricingService.calculateDistance(
        _pickupLat!,
        _pickupLng!,
        _destLat!,
        _destLng!,
      );
      final fare = _pricingService.calculateFare(_selectedRideType, distance);
      setState(() {
        _distance = distance;
        _estimatedFare = fare;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return AnnotatedRegion<SystemUiOverlayStyle>(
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
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          _buildSearchBar(),
          _buildServiceTabs(),
          if (_selectedServiceTab == 0) _buildVehicleTabs(),
          _buildPromoBanner(),
          _buildServicesSection(),
          _buildLocationInputs(),
          if (_estimatedFare != null) _buildFareEstimate(),
          _buildBookButton(),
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
                    color: _glass.textSecondary,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Adam',
                  style: GoogleFonts.plusJakartaSans(
                    color: _primaryText,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          CircleAvatar(
            radius: 21,
            backgroundColor: _accent,
            child: Text(
              'A',
              style: GoogleFonts.plusJakartaSans(
                color: Colors.black,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return GestureDetector(
      onTap: () => _selectLocation(isPickup: false),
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
                _destination ?? 'Where to?',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  color: _destination == null
                      ? _glass.textSecondary
                      : _primaryText,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _glass.glassColor,
                borderRadius: BorderRadius.circular(50),
                border: Border.all(color: _glass.glassBorder),
              ),
              child: Row(
                children: [
                  Icon(Icons.calendar_today, color: _primaryText, size: 14),
                  const SizedBox(width: 6),
                  Text(
                    'Later',
                    style: GoogleFonts.plusJakartaSans(
                      color: _primaryText,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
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
          final selected = index == _selectedServiceTab;
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: GestureDetector(
              onTap: () {
                setState(() => _selectedServiceTab = index);
                if (index == 1) {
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

  Widget _buildVehicleTabs() {
    final vehicles = [
      (Icons.directions_car_rounded, 'Car'),
      (Icons.electric_bike, 'Bike'),
      (Icons.airport_shuttle, 'Keke'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
      child: Row(
        children: List.generate(vehicles.length, (index) {
          final selected = index == _selectedVehicle;
          final vehicle = vehicles[index];
          return Padding(
            padding: const EdgeInsets.only(right: 10),
            child: GestureDetector(
              onTap: () {
                setState(() => _selectedVehicle = index);
                _calculateFare();
              },
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                decoration: BoxDecoration(
                  color: selected
                      ? _accent.withValues(alpha: 0.18)
                      : _glass.glassColor,
                  borderRadius: BorderRadius.circular(50),
                  border: Border.all(
                      color: selected ? _accent : _glass.glassBorder),
                ),
                child: Row(
                  children: [
                    Icon(vehicle.$1,
                        size: 15, color: selected ? _accent : _primaryText),
                    const SizedBox(width: 6),
                    Text(
                      vehicle.$2,
                      style: GoogleFonts.plusJakartaSans(
                        color: selected ? _accent : _primaryText,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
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
                  shape: BoxShape.circle,
                ),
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
                    borderRadius: BorderRadius.circular(50),
                  ),
                  child: Text(
                    'LIMITED OFFER',
                    style: GoogleFonts.plusJakartaSans(
                      color: _accent,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Book a ride\nin seconds',
                  style: GoogleFonts.plusJakartaSans(
                    color: _primaryText,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    height: 1.08,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Premium pickups with upfront pricing and nearby drivers.',
                  style: GoogleFonts.plusJakartaSans(
                    color: _glass.textSecondary,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: () => _selectLocation(isPickup: false),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 20, vertical: 9),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: Text(
                      'Book now',
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.black,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildServicesSection() {
    final services = [
      (Icons.directions_car_rounded, 'Ride'),
      (Icons.electric_bike, 'Bike'),
      (Icons.airport_shuttle, 'Keke'),
      (Icons.inventory_2_rounded, 'Package'),
      (Icons.fastfood_rounded, 'Food'),
    ];
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  'Our Services',
                  style: GoogleFonts.plusJakartaSans(
                    color: _primaryText,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _selectedTab = 1),
                child: Text(
                  'See all ->',
                  style: GoogleFonts.plusJakartaSans(
                    color: _accent,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: List.generate(services.length, (index) {
              final service = services[index];
              final active = index == _selectedVehicle && index < 3;
              return Padding(
                padding: const EdgeInsets.only(right: 12),
                child: GestureDetector(
                  onTap: () {
                    if (index < 3) {
                      setState(() => _selectedVehicle = index);
                      _calculateFare();
                    } else if (index == 3) {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const PackageScreen()));
                    } else {
                      Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const FoodScreen()));
                    }
                  },
                  child: GlassCard(
                    width: 88,
                    height: 96,
                    borderRadius: 20,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(service.$1, size: 28, color: _primaryText),
                        const SizedBox(height: 8),
                        Text(
                          service.$2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.plusJakartaSans(
                            color: _primaryText,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          width: 24,
                          height: 3,
                          decoration: BoxDecoration(
                            color: active ? _accent : Colors.transparent,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _buildLocationInputs() {
    return GlassCard(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      borderRadius: 20,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        children: [
          _LocationRow(
            dot: _GlowingDot(color: _glass.green),
            label: 'PICKUP',
            value: _pickupLocation ??
                (_currentPosition == null
                    ? 'Set pickup location'
                    : 'Current location'),
            muted: _pickupLocation == null,
            onTap: () => _selectLocation(isPickup: true),
          ),
          Container(
            width: 1,
            height: 18,
            color: _glass.glassBorder,
            margin: const EdgeInsets.only(left: 8, right: 0),
            alignment: Alignment.centerLeft,
          ),
          _LocationRow(
            dot: Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: _glass.textSecondary, width: 1.4),
              ),
            ),
            label: 'DESTINATION',
            value: _destination ?? 'Where to?',
            muted: _destination == null,
            onTap: () => _selectLocation(isPickup: false),
          ),
        ],
      ),
    );
  }

  Widget _buildFareEstimate() {
    return GlassCard(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      borderRadius: 18,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
      child: Row(
        children: [
          Icon(Icons.receipt_long_rounded, color: _accent, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              _distance == null
                  ? 'Upfront fare'
                  : '${_distance!.toStringAsFixed(1)} km trip',
              style: GoogleFonts.plusJakartaSans(
                  color: _glass.textSecondary, fontSize: 13),
            ),
          ),
          Text(
            '${AppConstants.currency}${_estimatedFare!.toStringAsFixed(0)}',
            style: GoogleFonts.plusJakartaSans(
              color: _primaryText,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookButton() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _bookRide,
          style: ElevatedButton.styleFrom(
            backgroundColor: isDark ? Colors.white : const Color(0xFF0D0D1A),
            foregroundColor: isDark ? Colors.black : Colors.white,
            minimumSize: const Size(double.infinity, 56),
            shape: const StadiumBorder(),
            elevation: 0,
          ),
          child: Text(
            'Book Ride',
            style: GoogleFonts.plusJakartaSans(
                fontSize: 16, fontWeight: FontWeight.w700),
          ),
        ),
      ),
    );
  }

  Future<void> _selectLocation({required bool isPickup}) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => LocationSearchScreen(
          title: isPickup ? 'Pickup Location' : 'Destination',
          initialValue: isPickup ? _pickupLocation : _destination,
        ),
      ),
    );

    if (result != null && mounted) {
      setState(() {
        if (isPickup) {
          _pickupLocation = result['description'];
          _pickupLat = result['lat'];
          _pickupLng = result['lng'];
        } else {
          _destination = result['description'];
          _destLat = result['lat'];
          _destLng = result['lng'];
        }
      });
      _calculateFare();
    }
  }

  void _bookRide() {
    if (_pickupLat == null || _destLat == null || _estimatedFare == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select pickup and destination')),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => RideRequestScreen(
          pickupLocation: _pickupLocation!,
          pickupLat: _pickupLat!,
          pickupLng: _pickupLng!,
          destination: _destination!,
          destLat: _destLat!,
          destLng: _destLng!,
          rideType: _selectedRideType,
          fare: _estimatedFare!,
        ),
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
              offset: const Offset(0, -4),
            ),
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
                            Icon(
                              tabs[index].$1,
                              size: 22,
                              color: selected
                                  ? activeIconColor
                                  : _glass.textSecondary,
                            ),
                            const SizedBox(height: 4),
                            Text(
                              tabs[index].$2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                color:
                                    selected ? _accent : _glass.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              width: 4,
                              height: 4,
                              decoration: BoxDecoration(
                                color: selected ? _accent : Colors.transparent,
                                shape: BoxShape.circle,
                              ),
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

class _LocationRow extends StatelessWidget {
  final Widget dot;
  final String label;
  final String value;
  final bool muted;
  final VoidCallback onTap;

  const _LocationRow({
    required this.dot,
    required this.label,
    required this.value,
    required this.muted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final primaryText = Theme.of(context).colorScheme.onSurface;
    return GestureDetector(
      onTap: onTap,
      child: Row(
        children: [
          SizedBox(width: 18, child: Center(child: dot)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    color: glass.textSecondary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    color: muted ? glass.textSecondary : primaryText,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlowingDot extends StatelessWidget {
  final Color color;

  const _GlowingDot({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.4), blurRadius: 8),
        ],
      ),
    );
  }
}

class _AmbientBackground extends StatelessWidget {
  const _AmbientBackground();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          top: -80,
          left: -80,
          child: _BlurCircle(
              size: 200, color: AppTheme.amber.withValues(alpha: 0.08)),
        ),
        const Positioned(
          bottom: 100,
          right: -60,
          child: _BlurCircle(size: 160, color: Color(0x147B5EA7)),
        ),
      ],
    );
  }
}

class _BlurCircle extends StatelessWidget {
  final double size;
  final Color color;

  const _BlurCircle({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return ImageFiltered(
      imageFilter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      ),
    );
  }
}
