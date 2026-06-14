import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:shared/shared.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/driver_ride_service.dart';
import '../../widgets/app_back_button.dart';

class DriverActiveRideScreen extends StatefulWidget {
  final RideModel ride;
  const DriverActiveRideScreen({super.key, required this.ride});

  @override
  State<DriverActiveRideScreen> createState() => _DriverActiveRideScreenState();
}

class _DriverActiveRideScreenState extends State<DriverActiveRideScreen> {
  final _rideService = DriverRideService();
  bool _arrivedAtPickup = false;

  Set<Marker> get _markers {
    final markers = <Marker>{};
    final parts = widget.ride.pickupLocation.split('|');
    final destParts = widget.ride.destination.split('|');
    if (parts.length >= 2) {
      final coords = parts[1].split(',');
      if (coords.length >= 2) {
        final lat = double.tryParse(coords[0]);
        final lng = double.tryParse(coords[1]);
        if (lat != null && lng != null) {
          markers.add(Marker(
            markerId: const MarkerId('pickup'),
            position: LatLng(lat, lng),
            icon:
                BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueBlue),
          ));
        }
      }
    }
    if (destParts.length >= 2) {
      final coords = destParts[1].split(',');
      if (coords.length >= 2) {
        final lat = double.tryParse(coords[0]);
        final lng = double.tryParse(coords[1]);
        if (lat != null && lng != null) {
          markers.add(Marker(
            markerId: const MarkerId('destination'),
            position: LatLng(lat, lng),
            icon: BitmapDescriptor.defaultMarkerWithHue(
                BitmapDescriptor.hueGreen),
          ));
        }
      }
    }
    return markers;
  }

  Future<void> _callPassenger() async {
    final uri = Uri.parse('tel:+2348012345678'); // TODO: get from ride/user doc
    if (await canLaunchUrl(uri)) await launchUrl(uri);
  }

  Future<void> _updateStatus(RideStatus status) async {
    try {
      await _rideService.updateRideStatus(widget.ride.id, status);
    } catch (e, s) {
      await LoggerService.error('DriverActiveRide', 'action_failed',
          errorMessage: e.toString(), stackTrace: s,
          appName: 'driver');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Something went wrong. Please try again.')),
        );
      }
      return;
    }
    if (status == RideStatus.completed && mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final pickup = widget.ride.pickupLocation.split('|')[0];
    final dest = widget.ride.destination.split('|')[0];

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Stack(
        children: [
          kIsWeb
              ? RepaintBoundary(
                  child: Container(
                    color: const Color(0xFF111122),
                    child: const Center(
                      child: Icon(
                        Icons.map_outlined,
                        color: Color(0xFF6C63FF),
                        size: 48,
                      ),
                    ),
                  ),
                )
              : RepaintBoundary(
                  child: GoogleMap(
                    initialCameraPosition: const CameraPosition(
                      target: LatLng(6.5244, 3.3792),
                      zoom: 14,
                    ),
                    markers: _markers,
                    myLocationEnabled: true,
                    myLocationButtonEnabled: false,
                  ),
                ),
          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(children: [
                    const AppBackButton(),
                    const Spacer(),
                    IconButton(
                      onPressed: _callPassenger,
                      icon: const Icon(Icons.phone, color: Colors.white),
                      style: IconButton.styleFrom(
                          backgroundColor: const Color(0xFF3ECF8E)),
                    ),
                  ]),
                ),
                const Spacer(),
                Container(
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1A2E),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _arrivedAtPickup
                                ? 'Heading to destination'
                                : 'Heading to pickup',
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 16,
                                fontWeight: FontWeight.bold),
                          ),
                          Text('₦${widget.ride.fare.toStringAsFixed(0)}',
                              style: const TextStyle(
                                  color: Color(0xFF3ECF8E),
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(children: [
                        const Icon(Icons.circle,
                            color: Color(0xFF6C63FF), size: 10),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(pickup,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 13),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis)),
                      ]),
                      const SizedBox(height: 6),
                      Row(children: [
                        const Icon(Icons.square_rounded,
                            color: Color(0xFF3ECF8E), size: 10),
                        const SizedBox(width: 8),
                        Expanded(
                            child: Text(dest,
                                style: const TextStyle(
                                    color: Colors.white, fontSize: 13),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis)),
                      ]),
                      const SizedBox(height: 16),
                      if (!_arrivedAtPickup)
                        ElevatedButton(
                          onPressed: () async {
                            if (mounted) {
                              setState(() => _arrivedAtPickup = true);
                            }
                            await _updateStatus(RideStatus.ongoing);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6C63FF),
                            minimumSize: const Size(double.infinity, 48),
                          ),
                          child: const Text('Arrived at Pickup'),
                        )
                      else
                        ElevatedButton(
                          onPressed: () => _updateStatus(RideStatus.completed),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF3ECF8E),
                            minimumSize: const Size(double.infinity, 48),
                          ),
                          child: const Text('Complete Ride',
                              style: TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold)),
                        ),
                    ],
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
