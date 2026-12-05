import 'package:flutter_test/flutter_test.dart';

import 'package:escaneo_red/services/file_cleaner_service.dart';
import 'package:escaneo_red/services/optimizer_actions.dart';
import 'package:escaneo_red/services/shizuku_service.dart';

void main() {
  test('un comando de Shizuku fallido lanza en vez de parecer éxito', () {
    expect(parseShellOutput('Success\nexit:0'), 'Success');
    expect(parseShellOutput('exit:0'), '');
    expect(() => parseShellOutput('Failure\nexit:1'), throwsException);
    expect(() => parseShellOutput('Unexpected error: x'), throwsException);
    expect(() => parseShellOutput(null), throwsException);
  });

  test('parseUids lee la lista completa de paquetes', () {
    expect(
      parseUids('package:com.a uid:10001\r\npackage:com.b uid:10002,1010002'),
      {'com.a': 10001, 'com.b': 10002},
    );
  });

  test('las apps esenciales no se pueden desactivar', () {
    const keyboard = 'com.teclado/.Servicio';
    const launcher = 'priority=0 isDefault=true\ncom.inicio/.Principal';
    for (final pkg in ['com.android.settings', 'com.teclado', 'com.inicio']) {
      expect(
        isEssentialApp(pkg, keyboard: keyboard, launcher: launcher),
        isTrue,
      );
    }
    expect(
      isEssentialApp('com.juego', keyboard: keyboard, launcher: launcher),
      isFalse,
    );
  });

  test('parsePackages lee los paquetes desactivados', () {
    expect(parsePackages('package:com.a\r\npackage:com.b'), {'com.a', 'com.b'});
    expect(parsePackages(''), isEmpty);
  });

  test('cancelar el diálogo de Android no se informa como borrado', () {
    expect(deleteResult(0, 3, toTrash: true).outcome, CleanOutcome.error);
    expect(deleteResult(3, 3, toTrash: false).outcome, CleanOutcome.done);
  });
}
