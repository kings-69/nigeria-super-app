import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Shared theme used by all apps in the platform.
/// Access colors via Theme.of(context).colorScheme or AppColors.of(context).
class AppTheme {
  // ── Brand palette ──────────────────────────────────────────
  static const Color primary = Color(0xFF6C63FF);
  static const Color accent = Color(0xFF3ECF8E);
  static const Color red = Color(0xFFFF4D4D);
  static const Color orange = Color(0xFFFFB347);

  // ── Dark palette ───────────────────────────────────────────
  static const Color _darkBg = Color(0xFF0D0D1A);
  static const Color _darkSurface = Color(0xFF111122);
  static const Color _darkCard = Color(0xFF1A1A2E);
  static const Color _darkBorder = Color(0xFF2D2D3D);
  static const Color _darkTextSec = Color(0xFF888888);

  // ── Light palette ──────────────────────────────────────────
  static const Color _lightBg = Color(0xFFF4F4F8);
  static const Color _lightSurface = Color(0xFFFFFFFF);
  static const Color _lightCard = Color(0xFFFFFFFF);
  static const Color _lightBorder = Color(0xFFE0E0EC);
  static const Color _lightTextSec = Color(0xFF666677);

  static ThemeData get dark => _build(
        brightness: Brightness.dark,
        bg: _darkBg,
        surface: _darkSurface,
        card: _darkCard,
        border: _darkBorder,
        textSec: _darkTextSec,
        onSurface: Colors.white,
      );

  static ThemeData get light => _build(
        brightness: Brightness.light,
        bg: _lightBg,
        surface: _lightSurface,
        card: _lightCard,
        border: _lightBorder,
        textSec: _lightTextSec,
        onSurface: const Color(0xFF1A1A2E),
      );

  static ThemeData _build({
    required Brightness brightness,
    required Color bg,
    required Color surface,
    required Color card,
    required Color border,
    required Color textSec,
    required Color onSurface,
  }) {
    final cs = ColorScheme.fromSeed(
      seedColor: primary,
      brightness: brightness,
      primary: primary,
      secondary: accent,
      surface: surface,
      onSurface: onSurface,
      error: red,
    ).copyWith(
      // expose card and border via surfaceContainerHighest / outline
      surfaceContainerHighest: card,
      outline: border,
      onSurfaceVariant: textSec,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: cs,
      scaffoldBackgroundColor: bg,
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: onSurface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      cardColor: card,
      dividerColor: border,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: textSec,
          side: BorderSide(color: border),
          minimumSize: const Size(double.infinity, 52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: card,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: border, width: 0.5),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: primary),
        ),
        labelStyle: TextStyle(color: textSec),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: primary,
        unselectedItemColor: textSec,
      ),
      extensions: [
        AppColors(
          background: bg,
          surface: surface,
          card: card,
          inputBg: card,
          textSecondary: textSec,
          border: border,
        ),
      ],
    );
  }
}

/// ThemeExtension for custom colors — access via AppColors.of(context).
class AppColors extends ThemeExtension<AppColors> {
  final Color background;
  final Color surface;
  final Color card;
  final Color inputBg;
  final Color textSecondary;
  final Color border;

  const AppColors({
    required this.background,
    required this.surface,
    required this.card,
    required this.inputBg,
    required this.textSecondary,
    required this.border,
  });

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;

  @override
  AppColors copyWith({
    Color? background, Color? surface, Color? card,
    Color? inputBg, Color? textSecondary, Color? border,
  }) => AppColors(
    background: background ?? this.background,
    surface: surface ?? this.surface,
    card: card ?? this.card,
    inputBg: inputBg ?? this.inputBg,
    textSecondary: textSecondary ?? this.textSecondary,
    border: border ?? this.border,
  );

  @override
  AppColors lerp(AppColors? other, double t) {
    if (other == null) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      card: Color.lerp(card, other.card, t)!,
      inputBg: Color.lerp(inputBg, other.inputBg, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      border: Color.lerp(border, other.border, t)!,
    );
  }
}

/// Persists theme preference to SharedPreferences.
class ThemePreference {
  static const _key = 'theme_mode';

  static Future<ThemeMode> load() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_key) == 'light' ? ThemeMode.light : ThemeMode.dark;
  }

  static Future<void> save(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, mode == ThemeMode.light ? 'light' : 'dark');
  }
}

/// Convenience extension on ColorScheme for driver app screens.
extension AppColorSchemeX on ColorScheme {
  Color get card => surfaceContainerHighest;
  Color get border => outline;
  Color get textSecondary => onSurfaceVariant;
  Color get appAccent => const Color(0xFF3ECF8E);
  Color get appRed => const Color(0xFFFF4D4D);
  Color get appOrange => const Color(0xFFFFB347);
}
