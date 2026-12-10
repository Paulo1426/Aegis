import 'package:flutter/material.dart';

import '../theme.dart';

/// Tema "Yacht club" (petróleo, marrón, gris y blanco roto) sobre vidrio, con Plus Jakarta Sans
/// (assets/fonts, licencia OFL). El menú de abajo del optimizador tiene sus
/// propios colores.
class PalaisTheme {
  PalaisTheme._();

  static const font = 'PlusJakartaSans';

  static const teal = Color(0xFF245F73);
  static const brown = Color(0xFF733E24);
  static const silver = Color(0xFFBBBDBC);
  static const ink = Color(0xFF181818);
  static const pureWhite = Color(0xFFFFFFFF);
  // Mismo fondo claro que el resto de la app (AppColors.cloudMist).
  static const paper = AppColors.cloudMist;

  static const _display = TextStyle(
    fontFamily: font,
    fontWeight: FontWeight.w800,
    color: teal,
  );

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: font,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: teal,
        onPrimary: pureWhite,
        secondary: brown,
        onSecondary: pureWhite,
        tertiary: silver,
        onTertiary: ink,
        surface: paper,
        onSurface: ink,
        error: Color(0xFFD92D4A),
        onError: pureWhite,
      ),
      // Transparente: el fondo líquido de cada pantalla se ve detrás.
      scaffoldBackgroundColor: Colors.transparent,
    );

    return base.copyWith(
      textTheme: base.textTheme
          .apply(bodyColor: ink, displayColor: teal)
          .copyWith(
            headlineLarge: _display.copyWith(
              fontSize: 32,
              letterSpacing: -0.8,
              height: 1.05,
            ),
            headlineMedium: _display.copyWith(
              fontSize: 24,
              letterSpacing: -0.5,
              height: 1.1,
            ),
            titleLarge: _display.copyWith(
              fontSize: 20,
              letterSpacing: -0.2,
              height: 1.2,
            ),
            labelLarge: const TextStyle(
              fontFamily: font,
              letterSpacing: 0.2,
              fontWeight: FontWeight.w600,
              color: teal,
            ),
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: teal,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: _display.copyWith(fontSize: 22, letterSpacing: -0.3),
      ),
      listTileTheme: const ListTileThemeData(textColor: ink),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: teal,
          foregroundColor: pureWhite,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(32),
          ),
          textStyle: const TextStyle(
            fontFamily: font,
            letterSpacing: 0.2,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: brown,
          side: const BorderSide(color: brown, width: 2),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(32),
          ),
          textStyle: const TextStyle(
            fontFamily: font,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: teal),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: silver.withValues(alpha: 0.3),
        side: BorderSide(color: teal.withValues(alpha: 0.3)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        labelStyle: const TextStyle(fontFamily: font, color: ink),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: pureWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
          borderSide: BorderSide(color: teal),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0x33245F73),
        thickness: 1,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: teal,
        foregroundColor: pureWhite,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: teal,
          selectedForegroundColor: pureWhite,
          foregroundColor: teal,
          side: const BorderSide(color: teal),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: teal,
        contentTextStyle: const TextStyle(fontFamily: font, color: pureWhite),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
