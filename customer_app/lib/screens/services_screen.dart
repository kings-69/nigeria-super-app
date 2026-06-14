import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../theme/app_theme.dart';
import '../widgets/glass_card.dart';
import '../widgets/skeletons.dart';

class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 600), () {
      if (mounted) setState(() => _isLoading = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: SafeArea(child: ServicesScreenSkeleton()));
    }

    final glass = Theme.of(context).extension<GlassTheme>()!;
    final primaryText = Theme.of(context).colorScheme.onSurface;
    final services = [
      const _ServiceSpec(
          Icons.directions_car_rounded, 'Ride', 'Fast daily pickups', null),
      const _ServiceSpec(
          Icons.fastfood_rounded, 'Food', 'Restaurants nearby', 'Soon'),
      const _ServiceSpec(
          Icons.inventory_2_rounded, 'Package', 'Send items safely', null),
      const _ServiceSpec(Icons.shopping_cart_rounded, 'Grocery',
          'Essentials delivered', 'Soon'),
      const _ServiceSpec(
          Icons.business_rounded, 'Business', 'Teams and accounts', 'Soon'),
      const _ServiceSpec(
          Icons.people_rounded, 'Share Ride', 'Split the route', 'Soon'),
    ];

    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Services',
                    style: GoogleFonts.plusJakartaSans(
                      color: primaryText,
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Go anywhere, get anything',
                    style: GoogleFonts.plusJakartaSans(
                      color: glass.textSecondary,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                childAspectRatio: 1,
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                physics: const BouncingScrollPhysics(),
                children: services
                    .map((service) => _ServiceCard(service: service))
                    .toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceSpec {
  final IconData icon;
  final String name;
  final String subtitle;
  final String? badge;

  const _ServiceSpec(this.icon, this.name, this.subtitle, this.badge);
}

class _ServiceCard extends StatelessWidget {
  final _ServiceSpec service;

  const _ServiceCard({required this.service});

  @override
  Widget build(BuildContext context) {
    final glass = Theme.of(context).extension<GlassTheme>()!;
    final primaryText = Theme.of(context).colorScheme.onSurface;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GlassCard(
      borderRadius: 20,
      padding: const EdgeInsets.all(20),
      child: Stack(
        children: [
          if (service.badge != null)
            Positioned(
              top: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: service.badge == 'New'
                      ? const Color(0xFF30D158)
                      : const Color(0xFFFF3B30),
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Text(
                  service.badge!,
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(service.icon,
                    size: 40,
                    color: isDark ? Colors.white : const Color(0xFF0D0D1A)),
                const SizedBox(height: 10),
                Text(
                  service.name,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    color: primaryText,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  service.subtitle,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    color: glass.textSecondary,
                    fontSize: 11,
                    height: 1.2,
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
