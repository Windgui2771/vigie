import 'package:flutter/material.dart';

/// Palette reprise de veldra-mobile (fond sombre, bleu/teal).
class VigieColors {
  VigieColors._();
  static const primary = Color(0xFF4F7CFF);
  static const accent = Color(0xFF00D2B8);
  static const success = Color(0xFF2ECC71);
  static const danger = Color(0xFFF04452);
  static const gold = Color(0xFFFFC34D);

  static bool dark = true;
  static Color background = const Color(0xFF0E1117);
  static Color surface = const Color(0xFF161B22);
  static Color surfaceRaised = const Color(0xFF1E242D);
  static Color border = const Color(0xFF2A313C);
  static Color text = const Color(0xFFEEF3F9);
  static Color textMuted = const Color(0xFFAEB9C4);

  static void apply(Brightness brightness) {
    dark = brightness == Brightness.dark;
    background = dark ? const Color(0xFF0E1117) : const Color(0xFFF6F8FA);
    surface = dark ? const Color(0xFF161B22) : const Color(0xFFFFFFFF);
    surfaceRaised = dark ? const Color(0xFF1E242D) : const Color(0xFFF0F3F6);
    border = dark ? const Color(0xFF2A313C) : const Color(0xFFD8DEE4);
    text = dark ? const Color(0xFFEEF3F9) : const Color(0xFF1F2328);
    textMuted = dark ? const Color(0xFFAEB9C4) : const Color(0xFF59636E);
  }
}

ThemeData buildTheme(Brightness brightness) {
  VigieColors.apply(brightness);
  final scheme = ColorScheme.fromSeed(
    seedColor: VigieColors.primary,
    brightness: brightness,
  ).copyWith(
    primary: VigieColors.primary,
    secondary: VigieColors.accent,
    surface: VigieColors.surface,
    error: VigieColors.danger,
  );

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: VigieColors.background,
    appBarTheme: AppBarTheme(
      backgroundColor: VigieColors.background,
      foregroundColor: VigieColors.text,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: VigieColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.all(Radius.circular(14)),
        side: BorderSide(color: VigieColors.border),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: VigieColors.surfaceRaised,
      border: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: VigieColors.surface,
      indicatorColor: const Color(0x334F7CFF),
    ),
  );
}
