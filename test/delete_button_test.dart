import 'package:escaneo_red/widgets/delete_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Pulsa el botón y deja correr la animación completa.
  Future<List<String>> press(
    WidgetTester tester, {
    required bool confirm,
    bool succeeds = true,
  }) async {
    final log = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DeleteButton(
            label: 'Borrar 2 seleccionado(s)',
            color: Colors.indigo,
            prepare: () async => !confirm
                ? null
                : () async {
                    log.add('work');
                    return succeeds;
                  },
            onFinished: () => log.add('done'),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(DeleteButton));
    for (var i = 0; i < 60; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    }
    return log;
  }

  testWidgets('trabaja y avisa al terminar la animación', (tester) async {
    expect(await press(tester, confirm: true), ['work', 'done']);
  });

  testWidgets('cancelar no hace nada', (tester) async {
    expect(await press(tester, confirm: false), isEmpty);
  });

  testWidgets('avisa aunque el botón desaparezca a mitad', (tester) async {
    var done = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: DeleteButton(
            label: 'Borrar',
            color: Colors.indigo,
            prepare: () async =>
                () async => true,
            onFinished: () => done = true,
          ),
        ),
      ),
    );
    await tester.tap(find.byType(DeleteButton));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 2));
    expect(done, isTrue);
  });

  testWidgets('si falla no se anuncia como terminado', (tester) async {
    expect(await press(tester, confirm: true, succeeds: false), ['work']);
  });
}
