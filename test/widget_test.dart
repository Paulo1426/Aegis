import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:escaneo_red/main.dart';
import 'package:escaneo_red/widgets/liquid_glass/liquid_glass_card.dart';

void main() {
  testWidgets('El menú muestra los módulos en tarjetas de vidrio', (
    tester,
  ) async {
    await tester.pumpWidget(const MyApp());

    expect(find.byType(LiquidGlassCard), findsNWidgets(3));
    expect(tester.takeException(), isNull);

    // Desmonta para cancelar el reloj del fondo animado.
    await tester.pumpWidget(const SizedBox());
  });
}
