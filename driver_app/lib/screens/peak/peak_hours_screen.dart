import 'package:flutter/material.dart';
import '../../widgets/app_back_button.dart';
import 'package:shared/shared.dart';

class PeakHoursScreen extends StatelessWidget {
  const PeakHoursScreen({super.key});

  static const _hours = [
    {'hour': '6am', 'level': 0.3},
    {'hour': '7am', 'level': 0.8},
    {'hour': '8am', 'level': 1.0},
    {'hour': '9am', 'level': 0.7},
    {'hour': '10am', 'level': 0.4},
    {'hour': '11am', 'level': 0.3},
    {'hour': '12pm', 'level': 0.5},
    {'hour': '1pm', 'level': 0.6},
    {'hour': '2pm', 'level': 0.4},
    {'hour': '3pm', 'level': 0.5},
    {'hour': '4pm', 'level': 0.7},
    {'hour': '5pm', 'level': 1.0},
    {'hour': '6pm', 'level': 0.9},
    {'hour': '7pm', 'level': 0.7},
    {'hour': '8pm', 'level': 0.5},
    {'hour': '9pm', 'level': 0.4},
  ];

  static const _tips = [
    '🌅 Be online by 7am for morning rush earnings',
    '🌆 5pm–7pm is the highest demand period',
    '🎉 Fridays and Saturdays have 40% more requests',
    '🏫 School areas peak at 7am and 3pm',
    '🏢 Business districts peak at 8am and 5pm',
  ];

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
          leading: const AppBackButton(), title: const Text('Peak Hours')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Busiest Hours Today',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text('Based on historical data for your area',
                      style: TextStyle(color: cs.textSecondary, fontSize: 12)),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: cs.card,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: cs.border, width: 0.5),
                    ),
                    child: Column(
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: _hours.map((h) {
                            final level = h['level'] as double;
                            final color = level >= 0.8
                                ? cs.appRed
                                : level >= 0.5
                                    ? cs.appOrange
                                    : cs.appAccent;
                            return Expanded(
                              child: Padding(
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 2),
                                child: Container(
                                  height: 80 * level,
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.8),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: _hours
                              .map((h) => Expanded(
                                    child: Text(h['hour'] as String,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                            color: cs.textSecondary,
                                            fontSize: 8)),
                                  ))
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    _Legend(color: cs.appRed, label: 'Very busy'),
                    const SizedBox(width: 16),
                    _Legend(color: cs.appOrange, label: 'Busy'),
                    const SizedBox(width: 16),
                    _Legend(color: cs.appAccent, label: 'Moderate'),
                  ]),
                  const SizedBox(height: 24),
                  const Text('Tips',
                      style:
                          TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 12),
                  ..._tips.map((t) => Container(
                        margin: const EdgeInsets.only(bottom: 10),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: cs.card,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: cs.border, width: 0.5),
                        ),
                        child: Text(t, style: const TextStyle(fontSize: 13)),
                      )),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  final Color color;
  final String label;
  const _Legend({required this.color, required this.label});

  @override
  Widget build(BuildContext context) => Row(children: [
        Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
                color: color, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 6),
        Text(label,
            style: TextStyle(
                color: Theme.of(context).colorScheme.textSecondary,
                fontSize: 11)),
      ]);
}
