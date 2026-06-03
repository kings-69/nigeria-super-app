import 'package:flutter/material.dart';

class _UberColors {
  static const background = Color(0xFF000000);
  static const surface = Color(0xFF1C1C1C);
  static const amber = Color(0xFFF5A623);
  static const textPrimary = Color(0xFFFFFFFF);
  static const textSecondary = Color(0xFFAAAAAA);
  static const danger = Color(0xFFFF3B30);
}

class ServicesScreen extends StatelessWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final services = [
      const _ServiceSpec(Icons.directions_car_filled_rounded, 'Ride', null),
      const _ServiceSpec(Icons.electric_rickshaw_rounded, 'Keke', 'New'),
      const _ServiceSpec(Icons.inventory_2_outlined, 'Package', null),
      const _ServiceSpec(Icons.fastfood_rounded, 'Food', 'Soon'),
    ];

    return Scaffold(
      backgroundColor: _UberColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Services',
                style: TextStyle(
                  color: _UberColors.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Go anywhere, get anything',
                style: TextStyle(
                  color: _UberColors.textSecondary,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 24),
              Expanded(
                child: GridView.builder(
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: services.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 1,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                  ),
                  itemBuilder: (_, index) => _ServiceCard(spec: services[index]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ServiceSpec {
  final IconData icon;
  final String label;
  final String? badge;

  const _ServiceSpec(this.icon, this.label, this.badge);
}

class _ServiceCard extends StatelessWidget {
  final _ServiceSpec spec;

  const _ServiceCard({required this.spec});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _UberColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          if (spec.badge != null)
            Positioned(
              left: 0,
              top: 0,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: spec.badge == 'New'
                      ? _UberColors.amber
                      : _UberColors.danger,
                  borderRadius: BorderRadius.circular(50),
                ),
                child: Text(
                  spec.badge!,
                  style: TextStyle(
                    color: spec.badge == 'New'
                        ? Colors.black
                        : _UberColors.textPrimary,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          Center(
            child: Icon(spec.icon, color: _UberColors.textPrimary, size: 48),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Text(
              spec.label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _UberColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
