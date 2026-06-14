import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GlassTheme extends ThemeExtension<GlassTheme> {
  final Color glassColor;
  final Color glassBorder;
  final Color textSecondary;
  final Color navBackground;
  final Color glassHover;
  final Color green;

  const GlassTheme({
    required this.glassColor,
    required this.glassBorder,
    required this.textSecondary,
    required this.navBackground,
    required this.glassHover,
    required this.green,
  });

  @override
  GlassTheme copyWith({
    Color? glassColor,
    Color? glassBorder,
    Color? textSecondary,
    Color? navBackground,
    Color? glassHover,
    Color? green,
  }) {
    return GlassTheme(
      glassColor: glassColor ?? this.glassColor,
      glassBorder: glassBorder ?? this.glassBorder,
      textSecondary: textSecondary ?? this.textSecondary,
      navBackground: navBackground ?? this.navBackground,
      glassHover: glassHover ?? this.glassHover,
      green: green ?? this.green,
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
    );
  }
}

class AppTheme {
  static const amber = Color(0xFFF5A623);
  static const darkBg = Color(0xFF0A0A0F);
  static const lightBg = Color(0xFFF0F2F8);
  static const green = Color(0xFF30D158);

  static ThemeData dark() {
    return _base(
      brightness: Brightness.dark,
      scaffold: darkBg,
      textPrimary: Colors.white,
      glass: const GlassTheme(
        glassColor: Color(0xFF1A1A25),
        glassBorder: Color(0x1AFFFFFF),
        textSecondary: Color(0x8CFFFFFF),
        navBackground: Color(0xF20F0F16),
        glassHover: Color(0x261A1A25),
        green: green,
      ),
    );
  }

  static ThemeData light() {
    return _base(
      brightness: Brightness.light,
      scaffold: lightBg,
      textPrimary: const Color(0xFF0D0D1A),
      glass: const GlassTheme(
        glassColor: Color(0xA6FFFFFF),
        glassBorder: Color(0xD9FFFFFF),
        textSecondary: Color(0x8C0D0D1A),
        navBackground: Color(0xF2F0F2F8),
        glassHover: Color(0x59FFFFFF),
        green: green,
      ),
    );
  }

  static ThemeData _base({
    required Brightness brightness,
    required Color scaffold,
    required Color textPrimary,
    required GlassTheme glass,
  }) {
    return ThemeData(
      brightness: brightness,
      scaffoldBackgroundColor: scaffold,
      colorScheme: ColorScheme.fromSeed(
        seedColor: amber,
        brightness: brightness,
        primary: amber,
        surface: glass.glassColor,
        onSurface: textPrimary,
        error: const Color(0xFFFF3B30),
      ),
      cardColor: brightness == Brightness.dark
          ? const Color(0xFF1A1A25)
          : Colors.white.withValues(alpha: 0.70),
      extensions: [glass],
      textTheme: GoogleFonts.plusJakartaSansTextTheme(
        brightness == Brightness.dark
            ? ThemeData.dark().textTheme
            : ThemeData.light().textTheme,
      ).apply(bodyColor: textPrimary, displayColor: textPrimary),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: glass.glassColor,
        contentTextStyle: GoogleFonts.plusJakartaSans(color: textPrimary),
        behavior: SnackBarBehavior.floating,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: brightness == Brightness.dark
              ? Colors.white
              : const Color(0xFFF5A623),
          foregroundColor:
              brightness == Brightness.dark ? Colors.black : Colors.white,
          elevation: 0,
          textStyle: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w700),
          shape: const StadiumBorder(),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: glass.glassColor,
        hintStyle: GoogleFonts.plusJakartaSans(color: glass.textSecondary),
        labelStyle: GoogleFonts.plusJakartaSans(color: glass.textSecondary),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(50),
          borderSide: BorderSide(color: glass.glassBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(50),
          borderSide: BorderSide(color: glass.glassBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(50),
          borderSide: const BorderSide(color: amber),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(color: amber),
      textSelectionTheme: const TextSelectionThemeData(cursorColor: amber),
      useMaterial3: true,
    );
  }
}
