import 'package:flutter/material.dart';

/// Paleta base de la app.
class AppColors {
  // Único color de acción: botones principales, énfasis, estados activos.
  static const signalOrange = Color(0xFFFF6B35);
  static const graphiteInk = Color(0xFF232629);
  static const paperWhite = Color(0xFFFFFFFF);
  // Verde de la marca: éxito / dispositivo conectado.
  static const verde = Color(0xFF2ECC71);
}

/// Neutros que cambian entre modo claro y oscuro. Los acentos de marca
/// (naranja, verde) siguen en [AppColors] y son iguales en los dos modos.
class Paleta extends ThemeExtension<Paleta> {
  const Paleta({
    required this.oscuro,
    required this.fondo,
    required this.superficie,
    required this.tinta,
    required this.tintaSuave,
    required this.borde,
    required this.apagado,
    required this.ventana,
    required this.vidrio,
    required this.brillo,
  });

  // Tema claro "editorial" (André Cândido): papel blanco, tinta casi negra,
  // acento oro/amarillo eléctrico muy puntual.
  static const claro = Paleta(
    oscuro: false,
    fondo: Color(0xFFFFFFFF),
    superficie: Color(0xFFFFFFFF),
    tinta: Color(0xFF111118), // Near-black ink
    tintaSuave: Color(0xFF7C7C7C), // Muted gray
    borde: Color(0xFFEAECEE), // Pale navigation edge
    apagado: Color(0xFFBDBDBD),
    ventana: Color(0xFFF7F5F1), // Warm paper
    vidrio: Color(0xFFFFFFFF),
    brillo: Color(0xFFFBBF0D), // Golden frame
  );

  // Tema oscuro: el mismo diseño "editorial" de arriba, invertido (el
  // "closing ink band" de la guía) en vez de un diseño aparte.
  static const noche = Paleta(
    oscuro: true,
    fondo: Color(0xFF111118), // Near-black ink
    superficie: Color(0xFF1C1C24),
    tinta: Color(0xFFFFFFFF),
    tintaSuave: Color(0xFF9A9AA0), // Gris suave legible sobre el fondo oscuro
    borde: Color(0xFF2C2B31),
    apagado: Color(0xFF55555C),
    ventana: Color(0xFF1C1C24),
    vidrio: Color(0xFF1C1C24),
    brillo: Color(0xFFFBBF0D), // Golden frame, igual que en claro
  );

  final bool oscuro;
  final Color fondo;
  final Color superficie;
  final Color tinta;
  final Color tintaSuave;
  final Color borde;
  final Color apagado;
  final Color ventana;
  // Relleno del vidrio y luz de sus bordes.
  final Color vidrio;
  final Color brillo;

  /// Color de acento ajustado para usarlo en textos: en claro se oscurece
  /// para que lea mejor; en oscuro casi no cambia porque los acentos ya
  /// contrastan. [strength] es cuánto se mezcla hacia el color de texto en
  /// claro (menor = acento más vivo); no afecta al modo oscuro.
  Color tonoTexto(Color acento, {double strength = 0.4}) =>
      oscuro ? legible(acento) : Color.lerp(acento, tinta, strength)!;

  /// En oscuro aclara los colores muy apagados hasta que se vean sobre el
  /// fondo; en claro los deja igual.
  Color legible(Color c) {
    if (!oscuro) return c;
    var r = c;
    for (var i = 0; i < 10 && r.computeLuminance() < 0.22; i++) {
      r = Color.lerp(r, tinta, 0.12)!;
    }
    return r;
  }

  @override
  Paleta copyWith() => this;

  @override
  Paleta lerp(Paleta? other, double t) =>
      t < 0.5 || other == null ? this : other;
}

extension PaletaDeContexto on BuildContext {
  Paleta get paleta => Theme.of(this).extension<Paleta>() ?? Paleta.claro;
}
