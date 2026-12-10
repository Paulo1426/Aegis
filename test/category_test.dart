import 'package:escaneo_red/screens/category_screen.dart';
import 'package:escaneo_red/widgets/delete_button.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const channel = MethodChannel('aegis/ram');

  Future<void> open(WidgetTester tester, Object? files) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (call) async => call.method == 'sharedFiles' ? files : null,
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: CategoryScreen(category: StorageCategory.documents),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('sin permiso se ofrece concederlo', (tester) async {
    await open(tester, null);
    expect(find.text('Permitir acceso'), findsOneWidget);
  });

  testWidgets('lista nombre, tamaño y carpeta; marcar muestra Borrar', (
    tester,
  ) async {
    await open(tester, [
      {
        'id': 7,
        'path': '/storage/emulated/0/Download/informe.pdf',
        'size': 3000000,
        'modified': 0,
      },
    ]);
    expect(find.text('informe.pdf'), findsOneWidget);
    expect(find.textContaining('3.0 MB'), findsOneWidget);
    expect(find.textContaining('Download'), findsOneWidget);

    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(
      tester.widget<DeleteButton>(find.byType(DeleteButton)).label,
      'Borrar 1 seleccionado(s)',
    );
  });
}
