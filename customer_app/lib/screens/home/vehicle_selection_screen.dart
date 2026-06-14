import "package:flutter/material.dart";
import "package:google_fonts/google_fonts.dart";
import "package:shared/shared.dart";
import "../../services/pricing_service.dart";
import "../../theme/app_theme.dart";
import "../../widgets/app_back_button.dart";
import "../../widgets/glass_card.dart";
import "../ride/ride_request_screen.dart";

const _amber = Color(0xFFF5A623);
const _darkBg = Color(0xFF0A0A0F);
const _lightBg = Color(0xFFF0F2F8);

class VehicleSelectionScreen extends StatefulWidget {
  final String pickupLocation;
  final double pickupLat;
  final double pickupLng;
  final String destination;
  final double destLat;
  final double destLng;
  final DateTime? scheduledTime;

  const VehicleSelectionScreen({
    super.key,
    required this.pickupLocation,
    required this.pickupLat,
    required this.pickupLng,
    required this.destination,
    required this.destLat,
    required this.destLng,
    this.scheduledTime,
  });

  @override
  State<VehicleSelectionScreen> createState() => _VehicleSelectionScreenState();
}

class _VehicleSelectionScreenState extends State<VehicleSelectionScreen> {
  int _selectedVehicle = 0;
  String _paymentMethod = "cash";
  late double _distance;
  late List<double> _fares;

  static const _vehicles = [
    (Icons.directions_car_rounded, "Car", "~5 min", RideType.car),
    (Icons.electric_bike, "Bike", "~3 min", RideType.bike),
    (Icons.airport_shuttle, "Keke", "~7 min", RideType.keke),
  ];

  @override
  void initState() {
    super.initState();
    final pricing = PricingService();
    _distance = pricing.calculateDistance(
      widget.pickupLat,
      widget.pickupLng,
      widget.destLat,
      widget.destLng,
    );
    _fares = [
      pricing.calculateFare(RideType.car, _distance),
      pricing.calculateFare(RideType.bike, _distance),
      pricing.calculateFare(RideType.keke, _distance),
    ];
  }

  void _bookRide() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => RideRequestScreen(
          pickupLocation: widget.pickupLocation,
          pickupLat: widget.pickupLat,
          pickupLng: widget.pickupLng,
          destination: widget.destination,
          destLat: widget.destLat,
          destLng: widget.destLng,
          rideType: _vehicles[_selectedVehicle].$4,
          fare: _fares[_selectedVehicle],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = Theme.of(context).colorScheme.onSurface;

    return Scaffold(
      backgroundColor: isDark ? _darkBg : _lightBg,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 20, 0),
              child: Row(
                children: [
                  const AppBackButton(),
                  Expanded(
                    child: Text(
                      "Choose a ride",
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        color: textPrimary,
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _RouteSummaryCard(
                      pickupLocation: widget.pickupLocation,
                      destination: widget.destination,
                      scheduledTime: widget.scheduledTime,
                    ),
                    const SizedBox(height: 16),
                    ...List.generate(_vehicles.length, (index) {
                      final vehicle = _vehicles[index];
                      return _VehicleOptionCard(
                        icon: vehicle.$1,
                        name: vehicle.$2,
                        eta: vehicle.$3,
                        fare: _fares[index],
                        selected: _selectedVehicle == index,
                        onTap: () => setState(() => _selectedVehicle = index),
                      );
                    }),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          "Payment",
                          style: GoogleFonts.plusJakartaSans(
                            color: textPrimary,
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 16),
                        _PaymentPill(
                          label: "💵  Cash",
                          selected: _paymentMethod == "cash",
                          onTap: () => setState(() => _paymentMethod = "cash"),
                        ),
                        const SizedBox(width: 10),
                        _PaymentPill(
                          label: "💳  Card",
                          selected: _paymentMethod == "card",
                          onTap: () => setState(() => _paymentMethod = "card"),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: SizedBox(
                width: double.infinity,
                height: 56,
                child: ElevatedButton(
                  onPressed: _bookRide,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _amber,
                    foregroundColor: Colors.black,
                    elevation: 0,
                    shape: const StadiumBorder(),
                  ),
                  child: Text(
                    "Book ${_vehicles[_selectedVehicle].$2}",
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RouteSummaryCard extends StatelessWidget {
  final String pickupLocation;
  final String destination;
  final DateTime? scheduledTime;

  const _RouteSummaryCard({
    required this.pickupLocation,
    required this.destination,
    required this.scheduledTime,
  });

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;

    return GlassCard(
      borderRadius: 16,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _RouteLine(
            marker: const _CircleMarker(),
            text: pickupLocation,
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 4, bottom: 4),
            child: Container(width: 1, height: 14, color: glass.glassBorder),
          ),
          _RouteLine(
            marker: _SquareMarker(color: glass.textSecondary),
            text: destination,
          ),
          if (scheduledTime != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.schedule, color: _amber, size: 14),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    "Scheduled: ${_formatDateTime(scheduledTime!)}",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.plusJakartaSans(
                      color: _amber,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  static String _formatDateTime(DateTime value) {
    final hour = value.hour.toString().padLeft(2, "0");
    final minute = value.minute.toString().padLeft(2, "0");
    return "${value.day}/${value.month}/${value.year} $hour:$minute";
  }
}

class _RouteLine extends StatelessWidget {
  final Widget marker;
  final String text;

  const _RouteLine({required this.marker, required this.text});

  @override
  Widget build(BuildContext context) {
    final textPrimary = Theme.of(context).colorScheme.onSurface;

    return Row(
      children: [
        marker,
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              color: textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _CircleMarker extends StatelessWidget {
  const _CircleMarker();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: const BoxDecoration(
        color: Color(0xFF34C759),
        shape: BoxShape.circle,
      ),
    );
  }
}

class _SquareMarker extends StatelessWidget {
  final Color color;

  const _SquareMarker({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        border: Border.all(color: color, width: 1.5),
        borderRadius: BorderRadius.circular(2),
      ),
    );
  }
}

class _VehicleOptionCard extends StatelessWidget {
  final IconData icon;
  final String name;
  final String eta;
  final double fare;
  final bool selected;
  final VoidCallback onTap;

  const _VehicleOptionCard({
    required this.icon,
    required this.name,
    required this.eta,
    required this.fare,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final textPrimary = Theme.of(context).colorScheme.onSurface;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: selected ? Border.all(color: _amber, width: 1.5) : null,
        ),
        child: GlassCard(
          borderRadius: 16,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: selected
                      ? _amber.withValues(alpha: 0.15)
                      : glass.glassColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  icon,
                  size: 36,
                  color: selected ? _amber : textPrimary,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  name,
                  style: GoogleFonts.plusJakartaSans(
                    color: textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    "₦${fare.toStringAsFixed(0)}",
                    style: GoogleFonts.plusJakartaSans(
                      color: selected ? _amber : textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    eta,
                    style: GoogleFonts.plusJakartaSans(
                      color: glass.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaymentPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: selected ? _amber.withValues(alpha: 0.15) : Colors.transparent,
          borderRadius: BorderRadius.circular(50),
          border: Border.all(color: selected ? _amber : glass.glassBorder),
        ),
        child: Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            color: selected ? _amber : Theme.of(context).colorScheme.onSurface,
            fontSize: 13,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
