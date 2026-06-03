import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared/shared.dart';
import '../extra_screens.dart';
import '../profile_screen.dart';
import '../services_screen.dart';
import '../trips_screen.dart';
import '../../services/location_service.dart';
import '../../services/pricing_service.dart';
import 'location_search_screen.dart';
import '../ride/ride_request_screen.dart';

class _UberColors {
  static const background = Color(0xFF000000);
  static const surface = Color(0xFF1C1C1C);
  static const surface2 = Color(0xFF2C2C2C);
  static const amber = Color(0xFFF5A623);
  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFFAAAAAA);
  static const inactive = Color(0xFF666666);
  static const success = Color(0xFF34C759);
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedTab = 0;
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
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: _UberColors.surface,
      systemNavigationBarIconBrightness: Brightness.light,
    ));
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

  RideType get _selectedRideType => _selectedVehicle == 0
      ? RideType.car
      : _selectedVehicle == 1
          ? RideType.bike
          : RideType.keke;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _UberColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: _buildCurrentTab()),
            _buildBottomNav(),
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
        return const ProfileScreen();
      default:
        return _buildHomeTab();
    }
  }

  Widget _buildHomeTab() {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopBar(),
          const SizedBox(height: 22),
          _buildSearchBar(),
          const SizedBox(height: 18),
          _buildPromoBanner(),
          const SizedBox(height: 24),
          _buildServicesHeader(),
          const SizedBox(height: 12),
          _buildServiceCards(),
          const SizedBox(height: 22),
          _buildLocationInputs(),
          if (_estimatedFare != null) ...[
            const SizedBox(height: 14),
            _buildFareEstimate(),
          ],
          const SizedBox(height: 18),
          _buildBookButton(),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return const Center(
      child: Text(
        'RideApp',
        style: TextStyle(
          color: _UberColors.textPrimary,
          fontSize: 20,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return GestureDetector(
      onTap: () => _selectLocation(isPickup: false),
      child: Container(
        height: 54,
        padding: const EdgeInsets.only(left: 18, right: 8),
        decoration: BoxDecoration(
          color: _UberColors.surface,
          borderRadius: BorderRadius.circular(50),
        ),
        child: Row(
          children: [
            const Icon(Icons.search, color: _UberColors.textSecondary, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _destination ?? 'Where to?',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _destination == null
                      ? _UberColors.textSecondary
                      : _UberColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Container(
              height: 38,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: _UberColors.surface2,
                borderRadius: BorderRadius.circular(50),
              ),
              child: const Row(
                children: [
                  Icon(Icons.calendar_today_outlined,
                      color: _UberColors.textPrimary, size: 15),
                  SizedBox(width: 6),
                  Text(
                    'Later',
                    style: TextStyle(
                      color: _UberColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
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

  Widget _buildPromoBanner() {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _UberColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Book a ride in seconds',
                  style: TextStyle(
                    color: _UberColors.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Fast pickups, upfront fares, and reliable drivers nearby.',
                  style: TextStyle(
                    color: _UberColors.textSecondary,
                    fontSize: 14,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 14),
                GestureDetector(
                  onTap: () => _selectLocation(isPickup: false),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                    decoration: BoxDecoration(
                      color: _UberColors.surface2,
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: const Text(
                      'Book now',
                      style: TextStyle(
                        color: _UberColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          const Icon(Icons.directions_car,
              size: 80, color: _UberColors.amber),
        ],
      ),
    );
  }

  Widget _buildServicesHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Our Services',
          style: TextStyle(
            color: _UberColors.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
        GestureDetector(
          onTap: () => setState(() => _selectedTab = 1),
          child: const Text(
            'See all',
            style: TextStyle(
              color: _UberColors.amber,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildServiceCards() {
    final services = [
      (Icons.directions_car_filled_rounded, 'Ride', () {
        setState(() => _selectedVehicle = 0);
        _calculateFare();
      }),
      (Icons.local_shipping_outlined, 'Delivery', () {
        setState(() => _selectedVehicle = 1);
        _calculateFare();
      }),
      (Icons.shopping_bag_outlined, 'Package', () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PackageScreen()),
        );
      }),
      (Icons.restaurant_rounded, 'Food', () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const FoodScreen()),
        );
      }),
    ];

    return SizedBox(
      height: 110,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: services.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (_, index) {
          final service = services[index];
          final selected = index == _selectedVehicle && index < 2;
          return GestureDetector(
            onTap: service.$3,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 100,
              height: 110,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _UberColors.surface,
                borderRadius: BorderRadius.circular(16),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: _UberColors.amber.withValues(alpha: 0.22),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        )
                      ]
                    : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(service.$1, color: _UberColors.textPrimary, size: 34),
                  const SizedBox(height: 14),
                  Text(
                    service.$2,
                    style: const TextStyle(
                      color: _UberColors.textPrimary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildLocationInputs() {
    return Stack(
      children: [
        Positioned(
          left: 13,
          top: 32,
          bottom: 32,
          child: Container(width: 1, color: _UberColors.surface2),
        ),
        Column(
          children: [
            _buildLocationCard(
              isPickup: true,
              dotColor: _UberColors.success,
              label: 'Pickup',
              value: _pickupLocation ??
                  (_currentPosition == null
                      ? 'Set pickup location'
                      : 'Current location'),
            ),
            const SizedBox(height: 10),
            _buildLocationCard(
              isPickup: false,
              dotColor: _UberColors.textSecondary,
              label: 'Destination',
              value: _destination ?? 'Where to?',
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildLocationCard({
    required bool isPickup,
    required Color dotColor,
    required String label,
    required String value,
  }) {
    final hasValue = isPickup ? _pickupLocation != null : _destination != null;
    return GestureDetector(
      onTap: () => _selectLocation(isPickup: isPickup),
      child: Row(
        children: [
          Container(
            width: 26,
            height: 26,
            alignment: Alignment.center,
            color: _UberColors.background,
            child: Container(
              width: 9,
              height: 9,
              decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
              decoration: BoxDecoration(
                color: _UberColors.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: _UberColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: hasValue
                          ? _UberColors.textPrimary
                          : _UberColors.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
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

  Widget _buildFareEstimate() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _UberColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.receipt_long_outlined,
              color: _UberColors.textSecondary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _distance == null
                  ? 'Upfront fare ready'
                  : '${_distance!.toStringAsFixed(1)} km trip',
              style: const TextStyle(
                color: _UberColors.textSecondary,
                fontSize: 14,
              ),
            ),
          ),
          Text(
            '${AppConstants.currency}${_estimatedFare!.toStringAsFixed(0)}',
            style: const TextStyle(
              color: _UberColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _bookRide,
        style: ElevatedButton.styleFrom(
          backgroundColor: _UberColors.textPrimary,
          foregroundColor: _UberColors.background,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(50),
          ),
        ),
        child: const Text(
          'Book Ride',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ),
    );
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
      (Icons.grid_view_rounded, 'Services'),
      (Icons.receipt_long_outlined, 'Activity'),
      (Icons.person_outline_rounded, 'Account'),
    ];

    return Container(
      decoration: const BoxDecoration(
        color: _UberColors.surface,
        border: Border(top: BorderSide(color: _UberColors.surface2, width: 1)),
      ),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(tabs.length, (index) {
          final selected = _selectedTab == index;
          final tab = tabs[index];
          return Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => setState(() => _selectedTab = index),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 46,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: selected ? _UberColors.surface2 : Colors.transparent,
                      borderRadius: BorderRadius.circular(50),
                    ),
                    child: Icon(
                      tab.$1,
                      color: selected
                          ? _UberColors.textPrimary
                          : _UberColors.inactive,
                      size: 22,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tab.$2,
                    style: TextStyle(
                      color: selected
                          ? _UberColors.textPrimary
                          : _UberColors.inactive,
                      fontSize: 11,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}
