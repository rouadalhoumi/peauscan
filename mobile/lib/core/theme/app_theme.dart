import 'package:flutter/material.dart';

/// Thème « glassmorphism » : dégradé bleu et lavande, cartes translucides,
/// boutons pilule indigo, texte bleu nuit (contraste élevé).
class AppTheme {
  // Palette tirée du modèle de design.
  static const Color ink = Color(0xFF1E1B5E); // texte et icônes (bleu nuit)
  static const Color inkSoft = Color(0xFF4A4885); // texte secondaire
  static const Color accent = Color(0xFF4F4FC4); // boutons (indigo)
  static const Color violet = Color(0xFF8B7AE6);
  static const Color sky = Color(0xFF6F9BEF);
  static const Color rose = Color(0xFFD97DB8);

  // Couleurs des 3 niveaux, réutilisées sur l'écran de résultats.
  static const Color levelLow = Color(0xFF2E7D32); // vert
  static const Color levelModerate = Color(0xFFEF6C00); // orange
  static const Color levelHigh = Color(0xFFC62828); // rouge

  static ThemeData get light {
    final scheme = ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.light,
    ).copyWith(
      primary: accent,
      onPrimary: Colors.white,
      secondary: violet,
      onSurface: ink,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      // Fond uni des écrans pas encore passés au dégradé : assorti au dégradé.
      scaffoldBackgroundColor: const Color(0xFFD3CCF5),
      textTheme: const TextTheme(
        headlineMedium:
            TextStyle(fontSize: 32, fontWeight: FontWeight.w700, color: ink),
        titleLarge:
            TextStyle(fontSize: 22, fontWeight: FontWeight.w600, color: ink),
        bodyLarge: TextStyle(fontSize: 18, height: 1.4, color: ink),
        bodyMedium: TextStyle(fontSize: 16, height: 1.4, color: ink),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle:
            TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: ink),
      ),
      // Gros boutons pilule, faciles à toucher.
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(56),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: ink,
          backgroundColor: const Color(0x80FFFFFF),
          minimumSize: const Size(64, 56),
          side: const BorderSide(color: Color(0xCCFFFFFF), width: 1.5),
          textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
          shape: const StadiumBorder(),
        ),
      ),
      cardTheme: const CardThemeData(
        elevation: 0,
        color: Color(0x80FFFFFF),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(24)),
          side: BorderSide(color: Color(0xA6FFFFFF)),
        ),
      ),
    );
  }
}