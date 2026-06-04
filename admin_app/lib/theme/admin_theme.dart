import 'package:flutter/material.dart';

const kBg = Color(0xFF0A0A0F);
const kSurface = Color(0xFF0F0F16);
const kCard = Color(0xFF1A1A25);
const kPrimary = Color(0xFFF5A623);
const kAccent = Color(0xFF30D158);
const kBorder = Color(0x1AFFFFFF);
const kTextSec = Color(0x8CFFFFFF);
const kRed = Color(0xFFFF3B30);
const kOrange = Color(0xFFF5A623);

const kSidebarWidth = 220.0;
const kSidebarCollapsed = 64.0;

ThemeData adminTheme() => ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: ColorScheme.fromSeed(
        seedColor: kPrimary,
        brightness: Brightness.dark,
        primary: kPrimary,
        secondary: kAccent,
        surface: kCard,
        onSurface: Colors.white,
      ),
      scaffoldBackgroundColor: kBg,
      cardColor: kCard,
    );

Widget statusBadge(String label, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.4), width: 0.5),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.bold)),
    );

Color rideStatusColor(String status) {
  switch (status) {
    case 'completed':
      return kAccent;
    case 'ongoing':
      return kPrimary;
    case 'accepted':
      return kOrange;
    case 'cancelled':
      return kRed;
    default:
      return kTextSec;
  }
}
