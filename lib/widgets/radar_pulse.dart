import 'package:flutter/material.dart';

import '../animations/ciclo_lento.dart';
import '../theme/palais_theme.dart';

/// Reemplaza al texto plano ("ningún dispositivo respondió") con ondas que
/// se expanden desde un ícono, mientras se espera el barrido (o para invitar
/// a iniciarlo). Quieto ([active]=false) cuando ya terminó sin resultados:
/// entonces solo queda el ícono. Con "reducir movimiento" del sistema nunca
/// se anima.
class RadarPulse extends StatefulWidget {
  const RadarPulse({
    super.key,
    this.active = true,
    this.icon = Icons.wifi_find,
    this.color,
  });

  final bool active;
  final IconData icon;
  // Color del ícono y su fondo; por defecto el teal de siempre.
  final Color? color;

  @override
  State<RadarPulse> createState() => _RadarPulseState();
}

class _RadarPulseState extends State<RadarPulse> {
  final _ciclo = CicloLento(periodo: const Duration(seconds: 2));

  void _actualizar() {
    _ciclo.activo =
        widget.active &&
        !MediaQuery.disableAnimationsOf(context) &&
        TickerMode.valuesOf(context).enabled;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _actualizar();
  }

  @override
  void didUpdateWidget(RadarPulse old) {
    super.didUpdateWidget(old);
    _actualizar();
  }

  @override
  void dispose() {
    _ciclo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? PalaisTheme.teal;
    return SizedBox(
      width: 160,
      height: 160,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (widget.active)
            CustomPaint(
              size: const Size(160, 160),
              painter: _RadarPainter(_ciclo, color),
            ),
          Container(
            width: 92,
            height: 92,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
          ),
          Icon(widget.icon, size: 56, color: color),
        ],
      ),
    );
  }
}

class _RadarPainter extends CustomPainter {
  _RadarPainter(this.ciclo, this.color) : super(repaint: ciclo);

  final CicloLento ciclo;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final maxR = size.shortestSide / 2;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    // Tres anillos desfasados: siempre hay uno naciendo, uno a mitad y uno
    // desvaneciéndose.
    for (final fase in [0.0, 1 / 3, 2 / 3]) {
      final t = (ciclo.value + fase) % 1.0;
      canvas.drawCircle(
        center,
        maxR * t,
        paint..color = color.withValues(alpha: (1 - t) * 0.6),
      );
    }
  }

  @override
  bool shouldRepaint(_RadarPainter old) => old.color != color;
}
