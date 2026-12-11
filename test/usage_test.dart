import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:escaneo_red/services/device_usage.dart';
import 'package:escaneo_red/widgets/usage_card.dart';

void main() {
  const base = DeviceUsage(
    ramTotal: 8000,
    ramAvailable: 3000,
    storageTotal: 1000,
    storageFree: 300,
  );

  test('usado, caché y disponible suman el total', () {
    expect(base.ramUsed, 5000);
    final split = splitCache(total: 1000, free: 300, cache: 100);
    expect(split.used + split.cacheShown + 300, 1000);
  });

  test('una caché mayor que lo ocupado no deja valores negativos', () {
    const odd = DeviceUsage(
      ramTotal: 1,
      ramAvailable: 2,
      storageTotal: 1000,
      storageFree: 900,
    );
    expect(odd.ramUsed, 0);
    final split = splitCache(total: 1000, free: 900, cache: 500);
    expect(split.cacheShown, 100);
    expect(split.used, 0);
  });

  testWidgets('la barra escribe el total y cada parte', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UsageCard(
            title: 'Batería',
            total: 100,
            format: (v) => '$v %',
            parts: const [
              ('Usada', 30, Colors.indigo),
              ('Disponible', 70, Colors.green),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Batería · 100 %'), findsOneWidget);
    expect(find.text('Usada 30 %'), findsOneWidget);
    expect(find.text('Disponible 70 %'), findsOneWidget);
  });
}
