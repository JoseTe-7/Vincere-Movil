import 'package:flutter/material.dart';

/// VincereHandball visual identity: midnight navy with a cyan / magenta replay accent.
abstract final class AppTheme {
  static const _cyan = Color(0xFF25C3E8);
  static const _cyanLight = Color(0xFF087FA8);
  static const _magenta = Color(0xFFD85AE8);

  static final dark = _build(Brightness.dark);
  static final light = _build(Brightness.light);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: isDark ? _cyan : _cyanLight,
      brightness: brightness,
      contrastLevel: 1,
    ).copyWith(
      primary: isDark ? _cyan : _cyanLight,
      onPrimary: isDark ? const Color(0xFF00141B) : Colors.white,
      secondary: isDark ? _magenta : const Color(0xFF982EAA),
      onSecondary: Colors.white,
      tertiary: const Color(0xFF8878F8),
      surface: isDark ? const Color(0xFF0B1524) : const Color(0xFFF6F9FC),
    );

    const primarySize = Size(64, 56);
    final textTheme = ThemeData(brightness: brightness).textTheme.apply(
      bodyColor: isDark ? const Color(0xFFEAF2FA) : const Color(0xFF162334),
      displayColor: isDark ? Colors.white : const Color(0xFF102033),
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      colorScheme: scheme,
      textTheme: textTheme,
      scaffoldBackgroundColor: Colors.transparent,
      cardTheme: CardThemeData(
        color: isDark ? const Color(0xFF12365C) : const Color(0xFFEAF4FC),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(19),
          side: BorderSide(color: isDark ? const Color(0xFF28527A) : const Color(0xFFC8DFEF)),
        ),
      ),
      canvasColor: isDark ? const Color(0xFF0B1524) : Colors.white,
      dividerColor: isDark ? const Color(0xFF26354A) : const Color(0xFFDCE5EE),
      materialTapTargetSize: MaterialTapTargetSize.padded,
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: isDark ? Colors.white : const Color(0xFF102033),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: primarySize,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          textStyle: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          minimumSize: primarySize,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: primarySize,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          side: BorderSide(color: scheme.primary.withValues(alpha: 0.65)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(minimumSize: const Size(48, 48))),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF12365C) : const Color(0xFFEAF4FC),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? const Color(0xFF17263A) : const Color(0xFF142235),
        contentTextStyle: const TextStyle(color: Colors.white),
      ),
    );
  }
}
