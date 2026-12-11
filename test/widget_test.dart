import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:escaneo_red/main.dart';
import 'package:escaneo_red/widgets/liquid_glass/liquid_glass_card.dart';

void main() {
  testWidgets('El menú muestra los módulos en tarjetas de vidrio', (
    tester,
  ) async {
    // El tamaño de prueba por defecto (800x600) es más ancho que alto, al
    // revés que cualquier teléfono real; con eso el menú (pensado para una
    // pantalla alta y angosta) se ve "corto" y desborda sin que sea un bug
    // real. Un alto de teléfono típico es representativo de verdad.
    await tester.binding.setSurfaceSize(const Size(400, 850));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MyApp());

    expect(find.byType(LiquidGlassCard), findsNWidgets(3));
    expect(tester.takeException(), isNull);

    // Desmonta para cancelar el reloj del fondo animado.
    await tester.pumpWidget(const SizedBox());
  });
}
