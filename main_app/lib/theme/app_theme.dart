import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class GlassTheme extends ThemeExtension<GlassTheme> {
  final Color glassColor;
  final Color glassBorder;
  final Color textSecondary;
  final Color amber;
  final Color green;
  const GlassTheme(
      {required this.glassColor,
      required this.glassBorder,
      required this.textSecondary,
      required this.amber,
      required this.green});
  @override
  GlassTheme copyWith(
          {Color? glassColor,
          Color? glassBorder,
          Color? textSecondary,
          Color? amber,
          Color? green}) =>
      GlassTheme(
          glassColor: glassColor ?? this.glassColor,
          glassBorder: glassBorder ?? this.glassBorder,
          textSecondary: textSecondary ?? this.textSecondary,
          amber: amber ?? this.amber,
          green: green ?? this.green);
  @override
  GlassTheme lerp(ThemeExtension<GlassTheme>? other, double t) {
    if (other is! GlassTheme) return this;
    return GlassTheme(
      glassColor: Color.lerp(glassColor, other.glassColor, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      amber: Color.lerp(amber, other.amber, t)!,
      green: Color.lerp(green, other.green, t)!,
    );
  }
}

class AppTheme {
  static const bg = Color(0xFF0A0A0F);
  static const lightBg = Color(0xFFF0F2F8);
  static const amber = Color(0xFFF5A623);
  static const green = Color(0xFF00D46A);
  static const purple = Color(0xFF7B5EA7);

  static ThemeData dark() => ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: bg,
        colorScheme: const ColorScheme.dark(
            primary: amber,
            secondary: green,
            surface: Color(0xFF111118),
            onSurface: Colors.white),
        extensions: const [
          GlassTheme(
              glassColor: Color(0x0FFFFFFF),
              glassBorder: Color(0x1AFFFFFF),
              textSecondary: Color(0x8CFFFFFF),
              amber: amber,
              green: green)
        ],
        textTheme:
            GoogleFonts.plusJakartaSansTextTheme(ThemeData.dark().textTheme)
                .apply(bodyColor: Colors.white, displayColor: Colors.white),
        snackBarTheme: SnackBarThemeData(
            backgroundColor: const Color(0xFF111118),
            contentTextStyle: GoogleFonts.plusJakartaSans(color: Colors.white),
            behavior: SnackBarBehavior.floating),
        elevatedButtonTheme: ElevatedButtonThemeData(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF5A623),
                foregroundColor: Colors.white,
                shape: const StadiumBorder(), elevation: 0)),
      );

  static ThemeData light() => ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: lightBg,
        colorScheme: const ColorScheme.light(
          primary: amber,
          secondary: green,
          surface: Colors.white,
          onSurface: Color(0xFF0D0D1A),
        ),
        extensions: [
          GlassTheme(
            glassColor: Colors.white.withValues(alpha: 0.65),
            glassBorder: Colors.white.withValues(alpha: 0.85),
            textSecondary: const Color(0xFF0D0D1A).withValues(alpha: 0.55),
            amber: amber,
            green: green,
          ),
        ],
        textTheme: GoogleFonts.plusJakartaSansTextTheme(
          ThemeData(brightness: Brightness.light).textTheme,
        ).apply(
          bodyColor: const Color(0xFF0D0D1A),
          displayColor: const Color(0xFF0D0D1A),
        ),
        snackBarTheme: SnackBarThemeData(
          backgroundColor: Colors.white,
          contentTextStyle:
              GoogleFonts.plusJakartaSans(color: const Color(0xFF0D0D1A)),
          behavior: SnackBarBehavior.floating,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFF5A623),
              foregroundColor: Colors.white,
              shape: const StadiumBorder(), elevation: 0),
        ),
      );
}
