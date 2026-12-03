import 'package:flutter/material.dart';

/// Tema "Pa'lais": sketchbook botánico editorial, dado por el usuario como
/// referencia de diseño completa (colores, tipografía, formas).
///
/// shortcut: sin las fuentes personalizadas de la referencia (hwt-artz,
/// Sandman_Fill, Axiforma, ITC Avant Garde, Caveat) ni las ilustraciones
/// botánicas en SVG — eso son assets nuevos que agregar al proyecto, fuera
/// de alcance de un cambio de tema. Se aproxima con 'sans-serif-condensed'
/// (fuente de sistema en Android, ya condensada) para titulares + mucho
/// letter-spacing, que es la señal tipográfica central de la referencia.
/// Si se necesita fidelidad total, agregar esas fuentes como assets después.
class PalaisTheme {
  PalaisTheme._();

  static const deepIndigo = Color(0xFF234386);
  static const honeyGold = Color(0xFFFFC400);
  static const burntOrange = Color(0xFFED7328);
  static const skyBlue = Color(0xFF6AA8DC);
  static const warmSand = Color(0xFFD2B68C);
  static const mintSage = Color(0xFFA2D3A6);
  static const inkBlack = Color(0xFF000000);
  static const pureWhite = Color(0xFFFFFFFF);
  static const creamPaper = Color(0xFFFBF9F6);

  static const _condensedDisplay = TextStyle(
    fontFamily: 'sans-serif-condensed',
    fontWeight: FontWeight.w700,
    color: deepIndigo,
  );

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: deepIndigo,
        onPrimary: pureWhite,
        secondary: burntOrange,
        onSecondary: pureWhite,
        tertiary: honeyGold,
        onTertiary: inkBlack,
        surface: creamPaper,
        onSurface: inkBlack,
        error: burntOrange,
        onError: pureWhite,
      ),
      scaffoldBackgroundColor: creamPaper,
    );

    return base.copyWith(
      textTheme: base.textTheme
          .apply(bodyColor: inkBlack, displayColor: deepIndigo)
          .copyWith(
            headlineLarge: _condensedDisplay.copyWith(
                fontSize: 32, letterSpacing: 1.4, height: 0.95),
            headlineMedium: _condensedDisplay.copyWith(
                fontSize: 24, letterSpacing: 1.2, height: 1.0),
            titleLarge: _condensedDisplay.copyWith(
                fontSize: 20, letterSpacing: 1.0, height: 1.1),
            labelLarge: const TextStyle(
                letterSpacing: 1.8,
                fontWeight: FontWeight.w600,
                color: deepIndigo),
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: creamPaper,
        foregroundColor: deepIndigo,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle:
            _condensedDisplay.copyWith(fontSize: 22, letterSpacing: 1.2),
      ),
      cardTheme: CardThemeData(
        color: pureWhite,
        elevation: 0,
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: inkBlack, width: 1),
        ),
      ),
      listTileTheme: const ListTileThemeData(textColor: inkBlack),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: deepIndigo,
          foregroundColor: pureWhite,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
          textStyle: const TextStyle(
              letterSpacing: 1.5,
              fontWeight: FontWeight.w600,
              fontSize: 13),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: burntOrange,
          side: const BorderSide(color: burntOrange, width: 2),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(32)),
          textStyle: const TextStyle(letterSpacing: 1.5, fontSize: 13),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: deepIndigo),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: mintSage.withValues(alpha: 0.3),
        side: const BorderSide(color: inkBlack, width: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        labelStyle: const TextStyle(color: inkBlack),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: pureWhite,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
          borderSide: BorderSide(color: inkBlack),
        ),
      ),
      dividerTheme: const DividerThemeData(color: inkBlack, thickness: 1),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: deepIndigo,
        foregroundColor: pureWhite,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: deepIndigo,
          selectedForegroundColor: pureWhite,
          foregroundColor: deepIndigo,
          side: const BorderSide(color: inkBlack),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: deepIndigo,
        contentTextStyle: const TextStyle(color: pureWhite),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
