import 'package:flutter/material.dart';

import '../theme.dart';

/// Un solo diseño "editorial" (André Cândido): Instrument Serif para
/// títulos, DM Sans para el resto, acento oro muy puntual. Claro y oscuro
/// son el mismo diseño con los colores invertidos (ver Paleta en
/// theme.dart), no dos diseños distintos. El menú de abajo del optimizador
/// tiene sus propios colores.
class PalaisTheme {
  PalaisTheme._();

  static const font = 'DMSans';
  static const display = 'InstrumentSerif';

  // Acentos de marca: salvia, terracota y verde grisáceo apagado, iguales en
  // ambos temas (solo tiñen íconos pequeños, no chocan con ninguno de los
  // dos fondos).
  static const teal = Color(0xFF456859);
  static const brown = Color(0xFF7A4B3A);
  static const silver = Color(0xFF7C8D83);
  static const goldRule = Color(0xFFFBBF0D); // Acento oro de la guía

  static ThemeData get light => _build(Paleta.claro);
  static ThemeData get dark => _build(Paleta.noche);

  static ThemeData _build(Paleta p) {
    final displayStyle = TextStyle(
      fontFamily: display,
      fontWeight: FontWeight.normal,
      color: p.tinta,
    );
    final base = ThemeData(
      useMaterial3: true,
      fontFamily: font,
      brightness: p.oscuro ? Brightness.dark : Brightness.light,
      colorScheme: ColorScheme(
        brightness: p.oscuro ? Brightness.dark : Brightness.light,
        primary: p.tinta,
        onPrimary: p.fondo,
        secondary: goldRule,
        onSecondary: p.fondo,
        tertiary: silver,
        onTertiary: p.tinta,
        surface: p.fondo,
        onSurface: p.tinta,
        error: const Color(0xFFD1495B),
        onError: Colors.white,
      ),
      // Transparente: el fondo líquido de cada pantalla se ve detrás.
      scaffoldBackgroundColor: Colors.transparent,
    );

    return base.copyWith(
      extensions: [p],
      textTheme: base.textTheme
          .apply(bodyColor: p.tinta, displayColor: p.tinta)
          .copyWith(
            headlineLarge: displayStyle.copyWith(fontSize: 32, height: 1.1),
            headlineMedium: displayStyle.copyWith(fontSize: 24, height: 1.1),
            titleLarge: displayStyle.copyWith(fontSize: 22, height: 1.2),
            labelLarge: TextStyle(
              fontFamily: font,
              letterSpacing: 0.2,
              fontWeight: FontWeight.w600,
              color: p.tinta,
            ),
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        foregroundColor: p.tinta,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: displayStyle.copyWith(fontSize: 24),
      ),
      listTileTheme: ListTileThemeData(textColor: p.tinta),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.tinta,
          foregroundColor: p.fondo,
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
          foregroundColor: p.tinta,
          side: BorderSide(color: p.tinta, width: 1.5),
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
        style: TextButton.styleFrom(foregroundColor: p.tinta),
      ),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: p.ventana,
        side: BorderSide(color: p.borde),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        labelStyle: TextStyle(fontFamily: font, color: p.tinta),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.ventana,
        border: OutlineInputBorder(
          borderRadius: const BorderRadius.all(Radius.circular(8)),
          borderSide: BorderSide(color: p.borde),
        ),
      ),
      dividerTheme: DividerThemeData(color: p.borde, thickness: 1),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: p.tinta,
        foregroundColor: p.fondo,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: p.tinta,
          selectedForegroundColor: p.fondo,
          foregroundColor: p.tinta,
          side: BorderSide(color: p.tinta),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: p.tinta,
        contentTextStyle: TextStyle(fontFamily: font, color: p.fondo),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }
}
