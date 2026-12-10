import 'package:flutter_test/flutter_test.dart';

import 'package:escaneo_red/services/battery_usage.dart';
import 'package:escaneo_red/services/device_usage.dart';
import 'package:escaneo_red/widgets/storage_chart.dart';

void main() {
  test('suma el tiempo en pantalla, incluso en los bordes de la ventana', () {
    final times = foregroundTimes(
      [
        ('antes', 'A', 2, 130), // abierta desde antes de la ventana
        ('b', 'A', 1, 200),
        ('b', 'B', 1, 250), // segunda pantalla de la misma app
        ('b', 'A', 2, 260),
        ('b', 'B', 2, 300),
        ('abierta', 'A', 1, 900), // sigue abierta
      ],
      100,
      1000,
    );
    expect(times, {'antes': 30, 'b': 100, 'abierta': 100});
  });

  test('el apagado corta el tiempo de lo que estaba abierto', () {
    expect(foregroundTimes([('a', 'A', 1, 10), ('', '', 26, 40)], 0, 1000), {
      'a': 30,
    });
  });

  test('menos de 1 GB va en MB', () {
    expect(formatSize(999000000), '999.0 MB');
    expect(formatSize(1000000000), '1.0 GB');
  });

  test('las porciones suman el total, con o sin detalle', () {
    for (final breakdown in [
      null,
      {'apps': 100, 'videos': 200, 'images': 50, 'audio': 10, 'documents': 40},
    ]) {
      final slices = storageSlices(
        total: 1000,
        free: 300,
        breakdown: breakdown,
        galleryImages: 50,
        galleryVideos: 200,
      );
      expect(slices.fold(0, (sum, s) => sum + s.$2), 1000);
    }
  });
}
