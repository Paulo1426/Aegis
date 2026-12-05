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
    cache: 100,
  );

  test('usado, caché y disponible suman el total', () {
    expect(base.ramUsed, 5000);
    expect(base.storageUsed + base.cacheShown + base.storageFree, 1000);
  });

  test('una caché mayor que lo ocupado no deja valores negativos', () {
    const odd = DeviceUsage(
      ramTotal: 1,
      ramAvailable: 2,
      storageTotal: 1000,
      storageFree: 900,
      cache: 500,
    );
    expect(odd.ramUsed, 0);
    expect(odd.cacheShown, 100);
    expect(odd.storageUsed, 0);
  });

  testWidgets('sin permiso ofrece activar la caché', (tester) async {
    var asked = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UsageCard(
            usage: const DeviceUsage(
              ramTotal: 8,
              ramAvailable: 3,
              storageTotal: 10,
              storageFree: 4,
            ),
            onAllowCache: () => asked = true,
          ),
        ),
      ),
    );
    expect(find.textContaining('Caché'), findsNothing);
    await tester.tap(find.text('Permitir ver la caché'));
    expect(asked, isTrue);
  });
}
