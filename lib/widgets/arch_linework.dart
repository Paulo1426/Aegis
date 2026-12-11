import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Fachada gótica simplificada: un arco apuntado central, dos más chicos a
/// los lados y un rosetón, en línea fina salvia. Dibujado a mano con Path
/// (sin SVG ni assets externos) como fondo decorativo detrás del escudo del
/// menú principal, inspirado en el motivo "Architectural linework" del
/// estilo Haleys.design que pidió el usuario.
class ArchLinework extends StatelessWidget {
  const ArchLinework({super.key, this.color = const Color(0xFF5A7C6B)});

  final Color color;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => CustomPaint(
      size: Size(constraints.maxWidth, constraints.maxHeight),
      painter: _ArchPainter(color),
    ),
  );
}

class _ArchPainter extends CustomPainter {
  _ArchPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final w = size.width;
    final h = size.height;

    void arch(double cx, double archW, double archH, double alpha) {
      final left = cx - archW / 2;
      final right = cx + archW / 2;
      final peakY = h - archH;
      final outer = Path()
        ..moveTo(left, h)
        ..quadraticBezierTo(left, peakY + archH * 0.1, cx, peakY)
        ..quadraticBezierTo(right, peakY + archH * 0.1, right, h);
      canvas.drawPath(outer, paint..color = color.withValues(alpha: alpha));
      final inset = archW * 0.12;
      final inner = Path()
        ..moveTo(left + inset, h)
        ..quadraticBezierTo(
          left + inset,
          peakY + archH * 0.2,
          cx,
          peakY + archH * 0.1,
        )
        ..quadraticBezierTo(
          right - inset,
          peakY + archH * 0.2,
          right - inset,
          h,
        );
      canvas.drawPath(
        inner,
        paint..color = color.withValues(alpha: alpha * 0.6),
      );
    }

    arch(w / 2, w * 0.56, h * 0.98, 0.3);
    arch(w * 0.16, w * 0.24, h * 0.52, 0.22);
    arch(w * 0.84, w * 0.24, h * 0.52, 0.22);

    // Rosetón centrado en el arco principal.
    final center = Offset(w / 2, h * 0.42);
    final maxR = w * 0.14;
    for (final r in [maxR, maxR * 0.62, maxR * 0.3]) {
      canvas.drawCircle(
        center,
        r,
        paint..color = color.withValues(alpha: 0.28),
      );
    }
    for (var i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final from =
          center + Offset(math.cos(angle), math.sin(angle)) * maxR * 0.3;
      final to = center + Offset(math.cos(angle), math.sin(angle)) * maxR;
      canvas.drawLine(from, to, paint..color = color.withValues(alpha: 0.22));
    }
  }

  @override
  bool shouldRepaint(_ArchPainter old) => old.color != color;
}
