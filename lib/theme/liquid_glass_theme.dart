import 'package:flutter/material.dart';

import '../theme.dart';

/// Valores del estilo "Liquid Glass": vidrio translúcido sutil sobre la
/// paleta de la app. Todos los widgets de `widgets/liquid_glass/` leen de
/// aquí para que el efecto sea igual en toda la app.
abstract final class LiquidGlass {
  // Desenfoque (sigma del BackdropFilter) y opacidad del relleno blanco.
  // Bajado de 20: menos costo por cuadro y el vidrio se sigue notando.
  static const glassBlur = 10.0;
  static const glassOpacity = 0.45;

  static const glassBorderWidth = 1.5;
  static const glassRadius = 24.0;

  // Sombra suave bajo el vidrio.
  static const glassShadowBlur = 30.0;
  static const glassShadowOpacity = 0.16;

  /// Relleno: más denso arriba que abajo, como luz que entra.
  static LinearGradient glassGradient(Paleta p) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [p.vidrio.withValues(alpha: 0.45), p.vidrio.withValues(alpha: 0.1)],
  );

  /// Borde: más brillante en la esquina superior izquierda.
  static LinearGradient glassBorderGradient(Paleta p) => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      p.brillo.withValues(alpha: 0.95),
      p.brillo.withValues(alpha: 0.45),
    ],
  );
}
