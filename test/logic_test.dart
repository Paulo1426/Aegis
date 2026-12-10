import 'package:flutter_test/flutter_test.dart';

import 'package:escaneo_red/services/file_cleaner_service.dart';

void main() {
  test('cancelar el diálogo de Android no se informa como borrado', () {
    expect(deleteResult(0, 3, toTrash: true).outcome, CleanOutcome.error);
    expect(deleteResult(3, 3, toTrash: false).outcome, CleanOutcome.done);
  });
}
