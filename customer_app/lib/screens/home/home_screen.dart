import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared/shared.dart';
import '../trips_screen.dart';
import '../profile_screen.dart';
import '../extra_screens.dart';
import '../../services/location_service.dart';
import '../../services/pricing_service.dart';
import '../../main.dart' show CustomerApp;
import 'location_search_screen.dart';
import '../ride/ride_request_screen.dart';

// ═══════════════════════════════════════════════════════════════
// HOME SCREEN COLOR CONSTANTS (dark-theme only, used internally)
// ═══════════════════════════════════════════════════════════════
class _HomeColors {
  static const background = Color(0xFF0D0D1A);
  static const surface = Color(0xFF111122);
  static const card = Color(0xFF1A1A2E);
  static const inputBg = Color(0xFF1E1E35);
  static const primary = Color(0xFF6C63FF);
  static const primaryLight = Color(0xFFA09BFF);
  static const primaryGlow = Color(0x336C63FF);
  static const accent = Color(0xFF3ECF8E);
  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFF888888);
  static const textHint = Color(0xFF555555);
  static const divider = Color(0xFF222233);
  static const border = Color(0xFF2D2D3D);
}

// ═══════════════════════════════════════════════════════════════
// MAIN HOME SCREEN
// ═══════════════════════════════════════════════════════════════
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  int _selectedService = 0;
  int _selectedVehicle = 0;
  int _selectedTab = 0;

  final _services = ['Ride', 'Food', 'Package', 'Grocery'];
  final _vehicles = [
    {'icon': '🚗', 'label': 'Car', 'price': '₦500 base', 'time': '3 min'},
    {'icon': '🏍', 'label': 'Bike', 'price': '₦200 base', 'time': '2 min'},
    {'icon': '🛺', 'label': 'Keke', 'price': '₦300 base', 'time': '4 min'},
  ];

  late AnimationController _pulseController;

  GoogleMapController? _mapController;
  final _locationService = LocationService();
  final _pricingService = PricingService();
  Position? _currentPosition;
  final LatLng _defaultLocation = const LatLng(6.5244, 3.3792); // Lagos

  // Driver markers on map
  final Set<Marker> _driverMarkers = {};
  StreamSubscription? _driversSub;
  int _nearbyDriverCount = 0;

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
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _getCurrentLocation();
    _listenToNearbyDrivers();
    _listenToNearbyDrivers();

    // Set dark status bar
    SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));
  }

  Future<void> _getCurrentLocation() async {
    final position = await _locationService.getCurrentLocation();
    if (position != null && mounted) {
      setState(() => _currentPosition = position);
      _mapController?.animateCamera(
        CameraUpdate.newLatLng(LatLng(position.latitude, position.longitude)),
      );
    }
  }

  void _listenToNearbyDrivers() {
    _driversSub = FirebaseFirestore.instance
        .collection('drivers')
        .where('is_online', isEqualTo: true)
        .where('status', isEqualTo: 'active')
        .limit(30)
        .snapshots()
        .listen((snap) {
      if (!mounted) return;
      final markers = <Marker>{};
      for (final doc in snap.docs) {
        final d = doc.data();
        final lat = (d['lat'] as num?)?.toDouble();
        final lng = (d['lng'] as num?)?.toDouble();
        if (lat == null || lng == null) continue;
        final isFull = d['is_vehicle_full'] == true;
        markers.add(Marker(
          markerId: MarkerId(doc.id),
          position: LatLng(lat, lng),
          icon: isFull
              ? BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueOrange)
              : BitmapDescriptor.defaultMarkerWithHue(
                  BitmapDescriptor.hueGreen),
          infoWindow: InfoWindow(
            title: isFull
                ? '🟡 FULL — ${d['name'] ?? 'Driver'}'
                : '🟢 ${d['name'] ?? 'Driver'}',
            snippet:
                isFull ? 'Vehicle full — cannot accept rides' : 'Available',
          ),
        ));
      }
      setState(() {
        _driverMarkers
          ..clear()
          ..addAll(markers);
        _nearbyDriverCount = markers.length;
      });
    }, onError: (_) {});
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

      final selectedRideType = _selectedVehicle == 0
          ? RideType.car
          : _selectedVehicle == 1
              ? RideType.bike
              : RideType.keke;

      final fare = _pricingService.calculateFare(selectedRideType, distance);

      setState(() {
        _distance = distance;
        _estimatedFare = fare;
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _mapController?.dispose();
    _driversSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _HomeColors.background,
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

  // ─── TAB CONTENT ──────────────────────────────────────────────
  Widget _buildCurrentTab() {
    switch (_selectedTab) {
      case 1:
        return const TripsScreen();
      case 2:
        return const _SettingsTab();
      case 3:
        return const ProfileScreen();
      default:
        return LayoutBuilder(
          builder: (context, constraints) {
            final screenHeight = MediaQuery.of(context).size.height;
            final isSmall = screenHeight < 750;
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(),
                  _buildServiceTabs(),
                  _buildMapArea(mapHeight: isSmall ? 140.0 : 180.0),
                  _buildLocationInputs(),
                  _buildVehicleSelector(),
                  _buildFareEstimate(),
                  _buildBookButton(),
                  const SizedBox(height: 16),
                ],
              ),
            );
          },
        );
    }
  }

  // ─── HEADER ───────────────────────────────────────────────────
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good afternoon,',
                style: TextStyle(
                  color: _HomeColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Text(
                    'Kings',
                    style: const TextStyle(
                      color: _HomeColors.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Text('👋', style: TextStyle(fontSize: 18)),
                ],
              ),
            ],
          ),
          Row(
            children: [
              // Notification bell
              GestureDetector(
                onTap: () => showModalBottomSheet(
                  context: context,
                  backgroundColor: Colors.transparent,
                  isScrollControlled: true,
                  builder: (_) => const NotificationsPanel(),
                ),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: _HomeColors.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: _HomeColors.border, width: 0.5),
                  ),
                  child: Stack(
                    children: [
                      const Center(
                        child: Icon(Icons.notifications_outlined,
                            color: _HomeColors.textSecondary, size: 20),
                      ),
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Container(
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: _HomeColors.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Avatar
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [_HomeColors.primary, _HomeColors.accent],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Center(
                  child: Text(
                    'K',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── SERVICE TABS ──────────────────────────────────────────────
  Widget _buildServiceTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        decoration: BoxDecoration(
          color: _HomeColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _HomeColors.border, width: 0.5),
        ),
        padding: const EdgeInsets.all(4),
        child: Row(
          children: List.generate(_services.length, (i) {
            final selected = i == _selectedService;
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  if (i == 0) {
                    setState(() => _selectedService = 0);
                  } else {
                    final screens = [
                      null,
                      const FoodScreen(),
                      const PackageScreen(),
                      const GroceryScreen()
                    ];
                    Navigator.push(context,
                        MaterialPageRoute(builder: (_) => screens[i]!));
                  }
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(vertical: 9),
                  decoration: BoxDecoration(
                    color: selected ? _HomeColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    _services[i],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color:
                          selected ? Colors.white : _HomeColors.textSecondary,
                      fontSize: 12,
                      fontWeight:
                          selected ? FontWeight.w600 : FontWeight.normal,
                    ),
                  ),
                ),
              ),
            );
          }),
        ),
      ),
    );
  }

  // ─── MAP AREA ──────────────────────────────────────────────────
  Widget _buildMapArea({double mapHeight = 180}) {
    final initialPosition = _currentPosition != null
        ? LatLng(_currentPosition!.latitude, _currentPosition!.longitude)
        : _defaultLocation;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: mapHeight,
          child: Stack(
            children: [
              kIsWeb
                  ? Container(
                      color: _HomeColors.surface,
                      child: CustomPaint(
                        painter: _HomeMapGridPainter(),
                        child: const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.map_outlined,
                                  color: _HomeColors.primary, size: 32),
                              SizedBox(height: 6),
                              Text('Add Google Maps API key',
                                  style: TextStyle(
                                      color: _HomeColors.textSecondary,
                                      fontSize: 11)),
                            ],
                          ),
                        ),
                      ),
                    )
                  : GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: initialPosition,
                        zoom: 14,
                      ),
                      markers: _driverMarkers,
                      myLocationEnabled: true,
                      myLocationButtonEnabled: false,
                      zoomControlsEnabled: false,
                      mapToolbarEnabled: false,
                      onMapCreated: (controller) => _mapController = controller,
                    ),

              // Drivers nearby badge
              Positioned(
                top: 12,
                right: 12,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: _HomeColors.primaryGlow,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                        color: _HomeColors.primary.withValues(alpha: 0.4),
                        width: 0.5),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: const BoxDecoration(
                          color: _HomeColors.accent,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        '$_nearbyDriverCount driver${_nearbyDriverCount == 1 ? '' : 's'} nearby',
                        style: const TextStyle(
                          color: _HomeColors.primaryLight,
                          fontSize: 10,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // My location button
              Positioned(
                bottom: 12,
                right: 12,
                child: GestureDetector(
                  onTap: _getCurrentLocation,
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: _HomeColors.card,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: _HomeColors.border, width: 0.5),
                    ),
                    child: const Icon(Icons.my_location,
                        color: _HomeColors.primary, size: 18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── LOCATION INPUTS ──────────────────────────────────────────
  Widget _buildLocationInputs() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 0),
      child: Container(
        margin: const EdgeInsets.only(top: 14),
        decoration: BoxDecoration(
          color: _HomeColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _HomeColors.border, width: 0.5),
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildLocationRow(
              icon: Icons.circle,
              iconColor: _HomeColors.primary,
              label: 'Pickup',
              hint: 'Your current location',
              hintColor: _HomeColors.textPrimary,
              isPickup: true,
            ),
            Padding(
              padding: const EdgeInsets.only(left: 4),
              child: Row(
                children: [
                  Container(
                    width: 1,
                    height: 20,
                    color: _HomeColors.divider,
                  ),
                ],
              ),
            ),
            _buildLocationRow(
              icon: Icons.square_rounded,
              iconColor: _HomeColors.accent,
              label: 'Destination',
              hint: 'Where to?',
              hintColor: _HomeColors.textHint,
              isPickup: false,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String hint,
    required Color hintColor,
    required bool isPickup,
  }) {
    return GestureDetector(
      onTap: () async {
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
      },
      child: Row(
        children: [
          Icon(icon, color: iconColor, size: 10),
          const SizedBox(width: 12),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: _HomeColors.inputBg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: _HomeColors.textSecondary,
                      fontSize: 10,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    (isPickup ? _pickupLocation : _destination) ?? hint,
                    style: TextStyle(
                      color: (isPickup ? _pickupLocation : _destination) != null
                          ? _HomeColors.textPrimary
                          : hintColor,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── VEHICLE SELECTOR ─────────────────────────────────────────
  Widget _buildVehicleSelector() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Row(
        children: List.generate(_vehicles.length, (i) {
          final selected = i == _selectedVehicle;
          final v = _vehicles[i];
          return Expanded(
            child: GestureDetector(
              onTap: () {
                setState(() => _selectedVehicle = i);
                _calculateFare();
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: EdgeInsets.only(right: i < 2 ? 8 : 0),
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
                decoration: BoxDecoration(
                  color: selected ? _HomeColors.surface : _HomeColors.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected ? _HomeColors.primary : _HomeColors.border,
                    width: selected ? 1.5 : 0.5,
                  ),
                ),
                child: Column(
                  children: [
                    Text(v['icon']!, style: const TextStyle(fontSize: 22)),
                    const SizedBox(height: 6),
                    Text(
                      v['label']!,
                      style: TextStyle(
                        color: selected
                            ? _HomeColors.textPrimary
                            : _HomeColors.textSecondary,
                        fontSize: 12,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.normal,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      v['price']!,
                      style: TextStyle(
                        color: selected
                            ? _HomeColors.primaryLight
                            : _HomeColors.textHint,
                        fontSize: 9,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: selected
                            ? _HomeColors.primaryGlow
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        v['time']!,
                        style: TextStyle(
                          color: selected
                              ? _HomeColors.primaryLight
                              : _HomeColors.textHint,
                          fontSize: 9,
                        ),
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

  // ─── FARE ESTIMATE ────────────────────────────────────────────
  Widget _buildFareEstimate() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: _HomeColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _HomeColors.border, width: 0.5),
        ),
        child: Row(
          children: [
            const Icon(Icons.info_outline,
                color: _HomeColors.textSecondary, size: 16),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (_estimatedFare != null) ...[
                    Text(
                      'Estimated fare: ${AppConstants.currency}${_estimatedFare!.toStringAsFixed(0)}',
                      style: const TextStyle(
                        color: _HomeColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (_distance != null)
                      Text(
                        'Distance: ${_distance!.toStringAsFixed(1)} km',
                        style: const TextStyle(
                          color: _HomeColors.textSecondary,
                          fontSize: 10,
                        ),
                      ),
                  ] else
                    const Text(
                      'No surge pricing — flat rate',
                      style: TextStyle(
                        color: _HomeColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _HomeColors.accent.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'Flat rate',
                style: TextStyle(
                  color: _HomeColors.accent,
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── BOOK BUTTON ──────────────────────────────────────────────
  Widget _buildBookButton() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
      child: GestureDetector(
        onTap: () {
          if (_pickupLat == null ||
              _destLat == null ||
              _estimatedFare == null) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('Please select pickup and destination')),
            );
            return;
          }

          final selectedRideType = _selectedVehicle == 0
              ? RideType.car
              : _selectedVehicle == 1
                  ? RideType.bike
                  : RideType.keke;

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
                rideType: selectedRideType,
                fare: _estimatedFare!,
              ),
            ),
          );
        },
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: _HomeColors.primary,
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Center(
            child: Text(
              'Find a Ride',
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.3,
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ─── BOTTOM NAV ───────────────────────────────────────────────
  Widget _buildBottomNav() {
    final tabs = [
      {'icon': Icons.home_rounded, 'label': 'Home'},
      {'icon': Icons.history_rounded, 'label': 'Trips'},
      {'icon': Icons.settings_outlined, 'label': 'Settings'},
      {'icon': Icons.person_outline_rounded, 'label': 'Profile'},
    ];

    return Container(
      decoration: BoxDecoration(
        color: _HomeColors.surface,
        border: Border(
          top: BorderSide(color: _HomeColors.divider, width: 0.5),
        ),
      ),
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: List.generate(tabs.length, (i) {
          final selected = i == _selectedTab;
          return GestureDetector(
            onTap: () => setState(() => _selectedTab = i),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                    color:
                        selected ? _HomeColors.primaryGlow : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    tabs[i]['icon'] as IconData,
                    color: selected
                        ? _HomeColors.primary
                        : _HomeColors.textSecondary,
                    size: 22,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  tabs[i]['label'] as String,
                  style: TextStyle(
                    color: selected
                        ? _HomeColors.primary
                        : _HomeColors.textSecondary,
                    fontSize: 10,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _HomeMapGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final grid = Paint()
      ..color = const Color(0xFF15152A)
      ..strokeWidth = 1;
    final road = Paint()
      ..color = const Color(0xFF1E1E35)
      ..strokeWidth = 6
      ..strokeCap = StrokeCap.round;
    for (double x = 0; x < size.width; x += 30) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += 30) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }
    canvas.drawLine(Offset(0, size.height * 0.4),
        Offset(size.width, size.height * 0.4), road);
    canvas.drawLine(Offset(size.width * 0.3, 0),
        Offset(size.width * 0.3, size.height), road);
    canvas.drawLine(Offset(size.width * 0.7, 0),
        Offset(size.width * 0.7, size.height), road);
  }

  @override
  bool shouldRepaint(covariant CustomPainter _) => false;
}

// ─── SETTINGS TAB ─────────────────────────────────────────────
class _SettingsTab extends StatefulWidget {
  const _SettingsTab();
  @override
  State<_SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<_SettingsTab> {
  bool _isDark = true;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _isDark = Theme.of(context).brightness == Brightness.dark;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bg = theme.scaffoldBackgroundColor;
    final cardColor = theme.cardColor;
    final primary = theme.colorScheme.primary;
    final onSurface = theme.colorScheme.onSurface;
    final textSec = theme.textTheme.bodySmall?.color ?? Colors.grey;
    final border = theme.dividerColor;
    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(title: const Text('Settings'), backgroundColor: bg),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: border, width: 0.5),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                  Icon(_isDark ? Icons.dark_mode : Icons.light_mode,
                      color: primary, size: 22),
                  const SizedBox(width: 12),
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_isDark ? 'Dark Mode' : 'Light Mode',
                            style: TextStyle(
                                color: onSurface, fontWeight: FontWeight.w600)),
                        Text('Tap to switch theme',
                            style: TextStyle(color: textSec, fontSize: 12)),
                      ]),
                ]),
                Switch(
                  value: _isDark,
                  activeThumbColor: primary,
                  onChanged: (val) {
                    setState(() => _isDark = val);
                    final mode = val ? ThemeMode.dark : ThemeMode.light;
                    CustomerApp.of(context)?.setThemeMode(mode);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
