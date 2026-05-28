import 'package:flutter/material.dart';

// Colors
const kBg = Color(0xFF0D0D1A);
const kSurface = Color(0xFF111122);
const kCard = Color(0xFF1A1A2E);
const kPrimary = Color(0xFF6C63FF);
const kAccent = Color(0xFF3ECF8E);
const kBorder = Color(0xFF2D2D3D);
const kTextSec = Color(0xFF888888);
const kRed = Color(0xFFFF4D4D);
const kOrange = Color(0xFFFFB347);

// Sidebar width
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
        surface: kSurface,
      ),
      scaffoldBackgroundColor: kBg,
      appBarTheme: const AppBarTheme(
        backgroundColor: kSurface,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      cardTheme: CardThemeData(
        color: kCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: kBorder, width: 0.5),
        ),
        elevation: 0,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: kCard,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: kBorder, width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: kPrimary),
        ),
        labelStyle: const TextStyle(color: kTextSec),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: kPrimary,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        ),
      ),
      dataTableTheme: DataTableThemeData(
        headingRowColor: WidgetStateProperty.all(kSurface),
        dataRowColor: WidgetStateProperty.all(kCard),
        headingTextStyle: const TextStyle(
            color: kTextSec, fontWeight: FontWeight.w600, fontSize: 12),
        dataTextStyle: const TextStyle(color: Colors.white, fontSize: 13),
        dividerThickness: 0.5,
      ),
    );

// Status badge helper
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
