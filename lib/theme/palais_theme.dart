import 'package:flutter/material.dart';

import '../theme.dart';

/// Dos temas: "catedral" (Haleys.design, oscuro) y "editorial" (André
/// Cândido, claro). Los acentos de marca (teal/brown/silver) son los mismos
/// en los dos: solo cambian fondo, tinta y tipografía. El menú de abajo del
/// optimizador tiene sus propios colores.
class PalaisTheme {
  PalaisTheme._();

  // Acentos de marca: salvia, terracota y verde grisáceo apagado, iguales en
  // ambos temas (se ven bien tanto sobre blanco como sobre el bosque oscuro).
  static const teal = Color(0xFF456859);
  static const brown = Color(0xFF7A4B3A);
  static const silver = Color(0xFF7C8D83);

  // --- Tema oscuro "catedral": Almendra + Cormorant Garamond ---
  static const font = 'CormorantGaramond';
  static const display = 'Almendra';
  static const metaFont = 'OldStandardTT';
  static const signatureFont = 'PinyonScript';

  // El oro de la guía es solo para metadatos (fechas, categorías): nunca
  // relleno de botón ni ícono grande, para no perder contraste.
  static const gold = Color(0xFFBEAD89);
  static const ink = Color(0xFFF8F2DE); // Marfil cálido: texto por defecto
  static const pureWhite = Color(0xFFF8F2DE); // Marfil sobre el acento salvia
  static const paper = Color(0xFF143930); // Papel de bosque oscuro
  static const recess = Color(0xFF12332B); // Fondo recesado (tarjetas, campos)

  static const _display = TextStyle(
    fontFamily: display,
    fontWeight: FontWeight.normal,
    color: ink,
  );

  static ThemeData get dark {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: font,
      brightness: Brightness.dark,
      colorScheme: const ColorScheme.dark(
        primary: teal,
        onPrimary: pureWhite,
        secondary: brown,
        onSecondary: pureWhite,
        tertiary: silver,
        onTertiary: ink,
        surface: paper,
        onSurface: ink,
        error: Color(0xFFD1495B),
        onError: pureWhite,
      ),
      // Transparente: el fondo líquido de cada pantalla se ve detrás.
      scaffoldBackgroundColor: Colors.transparent,
    );

    return base.copyWith(
      extensions: const [Paleta.noche],
      textTheme: base.textTheme
          .apply(bodyColor: ink, displayColor: ink)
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
              color: ink,
            ),
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: ink,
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
          foregroundColor: gold,
          side: const BorderSide(color: gold, width: 2),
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
        style: TextButton.styleFrom(foregroundColor: ink),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: silver.withValues(alpha: 0.3),
        side: BorderSide(color: teal.withValues(alpha: 0.5)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        labelStyle: const TextStyle(fontFamily: font, color: ink),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: recess,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
          borderSide: BorderSide(color: teal),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0x33456859),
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
          foregroundColor: ink,
          side: const BorderSide(color: teal),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: recess,
        contentTextStyle: const TextStyle(fontFamily: font, color: pureWhite),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  // --- Tema claro "editorial" (André Cândido): Instrument Serif + DM Sans ---
  static const fontClaro = 'DMSans';
  static const displayClaro = 'InstrumentSerif';
  static const inkClaro = Color(0xFF111118); // Near-black ink
  static const mutedGray = Color(0xFF7C7C7C);
  static const goldRule = Color(0xFFFBBF0D); // Golden frame
  static const warmPaper = Color(0xFFF7F5F1);

  static const _displayClaro = TextStyle(
    fontFamily: displayClaro,
    fontWeight: FontWeight.normal,
    color: inkClaro,
  );

  static ThemeData get light {
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: fontClaro,
      brightness: Brightness.light,
      colorScheme: const ColorScheme.light(
        primary: inkClaro,
        onPrimary: Colors.white,
        secondary: teal,
        onSecondary: Colors.white,
        tertiary: silver,
        onTertiary: inkClaro,
        surface: Colors.white,
        onSurface: inkClaro,
        error: Color(0xFFD1495B),
        onError: Colors.white,
      ),
      scaffoldBackgroundColor: Colors.transparent,
    );

    return base.copyWith(
      extensions: const [Paleta.claro],
      textTheme: base.textTheme
          .apply(bodyColor: inkClaro, displayColor: inkClaro)
          .copyWith(
            headlineLarge: _displayClaro.copyWith(fontSize: 32, height: 1.1),
            headlineMedium: _displayClaro.copyWith(fontSize: 24, height: 1.1),
            titleLarge: _displayClaro.copyWith(fontSize: 22, height: 1.2),
            labelLarge: const TextStyle(
              fontFamily: fontClaro,
              letterSpacing: 0.2,
              fontWeight: FontWeight.w600,
              color: inkClaro,
            ),
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: inkClaro,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: _displayClaro.copyWith(fontSize: 24),
      ),
      listTileTheme: const ListTileThemeData(textColor: inkClaro),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: inkClaro,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(32),
          ),
          textStyle: const TextStyle(
            fontFamily: fontClaro,
            letterSpacing: 0.2,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: inkClaro,
          side: const BorderSide(color: inkClaro, width: 1.5),
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(32),
          ),
          textStyle: const TextStyle(
            fontFamily: fontClaro,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: inkClaro),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: warmPaper,
        side: const BorderSide(color: Color(0xFFEAECEE)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        labelStyle: const TextStyle(fontFamily: fontClaro, color: inkClaro),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: warmPaper,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(8)),
          borderSide: BorderSide(color: Color(0xFFEAECEE)),
        ),
      ),
      dividerTheme: const DividerThemeData(
        color: Color(0xFFBDBDBD),
        thickness: 1,
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: inkClaro,
        foregroundColor: Colors.white,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: inkClaro,
          selectedForegroundColor: Colors.white,
          foregroundColor: inkClaro,
          side: const BorderSide(color: inkClaro),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: inkClaro,
        contentTextStyle: const TextStyle(
          fontFamily: fontClaro,
          color: Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
