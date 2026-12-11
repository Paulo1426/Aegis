import 'dart:math';

import 'package:flutter/material.dart';

import '../services/device_usage.dart';
import 'liquid_glass/liquid_glass_card.dart';

typedef StorageSlice = (String, int, Color);

const _blue = Color(0xFF257DE0);
const _orange = Color(0xFFF47230);
const _aqua = Color(0xFF00B894);
const _yellow = Color(0xFFF2A600);
const _magenta = Color(0xFFEE7FAC);
const _violet = Color(0xFF6A4CE2);
const _teal = Color(0xFF17A2A2);
const _brown = Color(0xFF8D6E63);
const _gray = Color(0xFFD9D9D9);

/// Porciones del almacenamiento. "Sistema" es lo ocupado que no entra en las
/// demás. Sin [breakdown] (falta "Acceso a datos de uso") solo se conocen
/// fotos y videos de la galería.
List<StorageSlice> storageSlices({
  required int total,
  required int free,
  required Map<String, int>? breakdown,
  required int galleryImages,
  required int galleryVideos,
}) {
  int get(String key) => max(0, breakdown?[key] ?? 0);
  // Documentos/comprimidos/otros solo se separan con "Acceso a todos los
  // archivos"; sin él, un 0 en comprimidos/otros sería "no se sabe", no
  // "no hay", así que se muestran juntos como antes.
  final filesSplit = breakdown?['filesSplit'] == 1;
  final known = <StorageSlice>[
    if (breakdown != null) ('Aplicaciones', get('apps'), _blue),
    ('Videos', breakdown == null ? galleryVideos : get('videos'), _orange),
    ('Fotos', breakdown == null ? galleryImages : get('images'), _aqua),
    if (breakdown != null) ...[
      ('Audio', get('audio'), _yellow),
      if (filesSplit) ...[
        ('Documentos', get('documents'), _magenta),
        ('Comprimidos', get('compressed'), _teal),
        ('Otros', get('others'), _brown),
      ] else
        ('Documentos y otros', get('documents'), _magenta),
    ],
  ];
  final used = known.fold<int>(0, (sum, s) => sum + s.$2);
  final rest = max(0, total - free - used);
  return [
    ...known,
    (breakdown == null ? 'Sistema, apps y otros' : 'Sistema', rest, _violet),
    ('Libre', free, _gray),
  ];
}

/// Gráfico de torta con leyenda y tamaño de cada porción.
class StorageChart extends StatelessWidget {
  const StorageChart({
    super.key,
    required this.total,
    required this.slices,
    this.actions = const {},
  });

  final int total;
  final List<StorageSlice> slices;

  /// Qué hace tocar una fila de la leyenda, por su nombre.
  final Map<String, VoidCallback> actions;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassCard(
      blur: 0,
      borderRadius: 16,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(
            'Almacenamiento · ${formatSize(total)}',
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          CustomPaint(size: const Size.square(180), painter: _Pie(slices)),
          const SizedBox(height: 12),
          for (final (label, bytes, color) in slices)
            InkWell(
              onTap: actions[label],
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: actions.containsKey(label) ? 10 : 4,
                ),
                child: Row(
                  children: [
                    Icon(Icons.circle, size: 12, color: color),
                    const SizedBox(width: 8),
                    Expanded(child: Text(label)),
                    Text(formatSize(bytes)),
                    // Las filas sin flecha reservan su ancho para alinear.
                    SizedBox(
                      width: 24,
                      child: actions.containsKey(label)
                          ? const Icon(Icons.chevron_right, size: 20)
                          : null,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _Pie extends CustomPainter {
  const _Pie(this.slices);

  final List<StorageSlice> slices;

  @override
  void paint(Canvas canvas, Size size) {
    final sum = slices.fold(0, (sum, s) => sum + s.$2);
    if (sum == 0) return;
    final rect = Offset.zero & size;
    final gap = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = Colors.white;
    var start = -pi / 2;
    for (final (_, bytes, color) in slices) {
      if (bytes <= 0) continue;
      final sweep = bytes / sum * 2 * pi;
      canvas.drawArc(rect, start, sweep, true, Paint()..color = color);
      canvas.drawArc(rect, start, sweep, true, gap);
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(_Pie old) => old.slices != slices;
}
