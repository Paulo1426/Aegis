import 'package:flutter/material.dart';

/// Tema "catedral" (Haleys.design): papel de bosque oscuro, tinta marfil y
/// acento salvia, con Almendra para títulos y Cormorant Garamond para el
/// resto (assets/fonts, ambas licencia OFL). El menú de abajo del
/// optimizador tiene sus propios colores.
class PalaisTheme {
  PalaisTheme._();

  static const font = 'CormorantGaramond';
  static const display = 'Almendra';
  static const metaFont = 'OldStandardTT';
  static const signatureFont = 'PinyonScript';

  // "teal"/"brown"/"silver" se quedan con esos nombres (ya los usan varias
  // pantallas) pero ahora son los tres acentos de la paleta catedral: salvia,
  // terracota y un verde grisáceo apagado.
  static const teal = Color(0xFF456859); // Salvia (ícono/acento principal)
  static const brown = Color(0xFF7A4B3A); // Terracota (segundo acento)
  static const silver = Color(0xFF7C8D83); // Verde grisáceo (tercer acento)
  // El oro de la guía es solo para metadatos (fechas, categorías): nunca
  // relleno de botón ni ícono grande, para no perder contraste.
  static const gold = Color(0xFFBEAD89);
  static const ink = Color(0xFFF8F2DE); // Marfil cálido: texto por defecto
  // Antes blanco puro; ahora el marfil que va encima del acento salvia.
  static const pureWhite = Color(0xFFF8F2DE);
  // Papel de bosque oscuro: mismo fondo que el resto de la app (Paleta.claro).
  static const paper = Color(0xFF143930);
  static const recess = Color(0xFF12332B); // Fondo recesado (tarjetas, campos)

  static const _display = TextStyle(
    fontFamily: display,
    fontWeight: FontWeight.normal,
    color: ink,
  );

  static ThemeData get light {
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
}
