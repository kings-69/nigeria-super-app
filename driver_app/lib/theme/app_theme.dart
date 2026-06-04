import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GlassTheme extends ThemeExtension<GlassTheme> {
  final Color glassColor;
  final Color glassBorder;
  final Color textSecondary;
  final Color navBackground;
  final Color glassHover;
  final Color green;
  final Color amber;
  final Color danger;

  const GlassTheme({
    required this.glassColor,
    required this.glassBorder,
    required this.textSecondary,
    required this.navBackground,
    required this.glassHover,
    required this.green,
    required this.amber,
    required this.danger,
  });

  @override
  GlassTheme copyWith({
    Color? glassColor,
    Color? glassBorder,
    Color? textSecondary,
    Color? navBackground,
    Color? glassHover,
    Color? green,
    Color? amber,
    Color? danger,
  }) {
    return GlassTheme(
      glassColor: glassColor ?? this.glassColor,
      glassBorder: glassBorder ?? this.glassBorder,
      textSecondary: textSecondary ?? this.textSecondary,
      navBackground: navBackground ?? this.navBackground,
      glassHover: glassHover ?? this.glassHover,
      green: green ?? this.green,
      amber: amber ?? this.amber,
      danger: danger ?? this.danger,
    );
  }

  @override
  GlassTheme lerp(ThemeExtension<GlassTheme>? other, double t) {
    if (other is! GlassTheme) return this;
    return GlassTheme(
      glassColor: Color.lerp(glassColor, other.glassColor, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      navBackground: Color.lerp(navBackground, other.navBackground, t)!,
      glassHover: Color.lerp(glassHover, other.glassHover, t)!,
      green: Color.lerp(green, other.green, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}

class AppTheme {
  static const green = Color(0xFF00D46A);
  static const amber = Color(0xFFF5A623);
  static const danger = Color(0xFFFF3B30);
  static const darkBg = Color(0xFF080D0F);
  static const lightBg = Color(0xFFEFF6F2);

  static ThemeData dark() => _base(
        brightness: Brightness.dark,
        scaffold: darkBg,
        textPrimary: Colors.white,
        glass: const GlassTheme(
          glassColor: Color(0x0FFFFFFF),
          glassBorder: Color(0x17FFFFFF),
          textSecondary: Color(0x8CFFFFFF),
          navBackground: Color(0xF20A1210),
          glassHover: Color(0x17111A16),
          green: green,
          amber: amber,
          danger: danger,
        ),
      );

  static ThemeData light() => _base(
        brightness: Brightness.light,
        scaffold: lightBg,
        textPrimary: const Color(0xFF081A10),
        glass: const GlassTheme(
          glassColor: Color(0xB3FFFFFF),
          glassBorder: Color(0xE6FFFFFF),
          textSecondary: Color(0x8C081A10),
          navBackground: Color(0xF2EFF6F2),
          glassHover: Color(0x66FFFFFF),
          green: green,
          amber: amber,
          danger: danger,
        ),
      );

  static ThemeData _base({
    required Brightness brightness,
    required Color scaffold,
    required Color textPrimary,
    required GlassTheme glass,
  }) {
    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      scaffoldBackgroundColor: scaffold,
      cardColor: brightness == Brightness.dark
          ? const Color(0xFF111A16)
          : Colors.white.withValues(alpha: 0.70),
      colorScheme: ColorScheme.fromSeed(
        seedColor: green,
        brightness: brightness,
        primary: green,
        secondary: amber,
        surface: brightness == Brightness.dark
            ? const Color(0xFF111A16)
            : Colors.white.withValues(alpha: 0.70),
        onSurface: textPrimary,
        error: danger,
      ),
      extensions: [glass],
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        brightness == Brightness.dark
            ? ThemeData.dark().textTheme
            : ThemeData.light().textTheme,
      ).apply(bodyColor: textPrimary, displayColor: textPrimary),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: brightness == Brightness.dark
            ? const Color(0xFF111A16)
            : Colors.white,
        contentTextStyle: GoogleFonts.plusJakartaSans(color: textPrimary),
        behavior: SnackBarBehavior.floating,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: green,
          foregroundColor: Colors.black,
          elevation: 0,
          textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800),
          shape: const StadiumBorder(),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: glass.glassColor,
        hintStyle: GoogleFonts.plusJakartaSans(color: glass.textSecondary),
        labelStyle: GoogleFonts.plusJakartaSans(color: glass.textSecondary),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: glass.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: green),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: glass.glassBorder),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: green),
      textSelectionTheme: const TextSelectionThemeData(cursorColor: green),
    );
  }
}
