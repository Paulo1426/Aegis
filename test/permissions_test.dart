import 'package:escaneo_red/screens/permissions_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('marca lo concedido y Continuar no vuelve a mostrarse', (
    tester,
  ) async {
    final calls = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('aegis/ram'),
      (call) async {
        calls.add(call.method);
        return call.method == 'specialAccess'
            ? {'usage': true, 'files': false, 'accessibility': false}
            : null;
      },
    );
    // Los diálogos de Android no existen aquí: sus plugins responden "denegado".
    for (final name in const [
      'flutter.baseflow.com/permissions/methods',
      'com.fluttercandies/photo_manager',
    ]) {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        MethodChannel(name),
        (call) async => switch (call.method) {
          'requestPermissions' => <int, int>{},
          'checkPermissionStatus' => 0,
          _ => 0,
        },
      );
    }
    await tester.pumpWidget(const MaterialApp(home: PermissionsScreen()));
    await tester.pump(const Duration(seconds: 1));

    expect(find.byIcon(Icons.check_circle), findsOneWidget);
    expect(find.text('Acceso a todos los archivos'), findsOneWidget);

    await tester.tap(find.text('Continuar'));
    await tester.pump(const Duration(seconds: 1));
    expect(calls, contains('finishSetup'));

    // Desmonta para cancelar el reloj del fondo animado.
    await tester.pumpWidget(const SizedBox());
  });
}
