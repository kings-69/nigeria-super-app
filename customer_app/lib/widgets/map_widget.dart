import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class MapWidget extends StatelessWidget {
  final LatLng initialPosition;
  final double zoom;
  final Set<Marker> markers;
  final void Function(GoogleMapController)? onMapCreated;

  const MapWidget({
    super.key,
    this.initialPosition = const LatLng(6.5244, 3.3792), // Lagos, Nigeria
    this.zoom = 14,
    this.markers = const {},
    this.onMapCreated,
  });

  @override
  Widget build(BuildContext context) {
    return GoogleMap(
      initialCameraPosition: CameraPosition(target: initialPosition, zoom: zoom),
      markers: markers,
      onMapCreated: onMapCreated,
      myLocationEnabled: true,
      myLocationButtonEnabled: true,
      zoomControlsEnabled: false,
    );
  }
}
