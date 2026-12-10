import 'dart:math';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';

/// Lo que hace el botón una vez confirmado; `false` si no se borró nada.
typedef Work = Future<bool> Function();

/// Botón de borrado animado: el bote abre la tapa y se traga las letras, el
/// botón se encoge a un círculo, un aro gira mientras se trabaja, el bote se
/// vacía y el botón vuelve a abrirse.
class DeleteButton extends StatefulWidget {
  const DeleteButton({
    super.key,
    required this.label,
    required this.color,
    required this.prepare,
    this.onFinished,
  });

  final String label;
  final Color color;

  /// Pregunta lo que haga falta y devuelve el trabajo; `null` si se cancela.
  final Future<Work?> Function()? prepare;

  /// Se llama al terminar un trabajo que salió bien, aunque el botón ya no esté.
  final VoidCallback? onFinished;

  @override
  State<DeleteButton> createState() => _DeleteButtonState();
}

class _DeleteButtonState extends State<DeleteButton>
    with TickerProviderStateMixin {
  late final _eat = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
    reverseDuration: const Duration(milliseconds: 500),
  );
  late final _spin = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );
  late final _finish = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1100),
  );
  bool _running = false;

  @override
  void dispose() {
    _eat.dispose();
    _spin.dispose();
    _finish.dispose();
    super.dispose();
  }

  Future<void> _press() async {
    if (_running) return;
    _running = true;
    // El botón puede desaparecer a mitad (se desmarca todo): el aviso va igual.
    final onFinished = widget.onFinished;
    try {
      final work = await widget.prepare!();
      if (work == null) return;
      // "Quitar animaciones" del sistema: se trabaja sin la coreografía.
      final animate = mounted && !MediaQuery.of(context).disableAnimations;
      if (animate) {
        // Ya confirmado: el trabajo se hace aunque el botón desaparezca.
        await _eat.forward(from: 0).orCancel.catchError((_) {});
        if (mounted) _spin.repeat();
      }
      final results = await Future.wait([
        work(),
        // El aro se alcanza a ver aunque el trabajo sea instantáneo.
        if (animate)
          Future.delayed(const Duration(milliseconds: 700), () => true),
      ]);
      if (mounted) _spin.stop();
      if (animate && mounted) {
        // Si no se borró nada, las letras vuelven a salir.
        final end = results.first ? _finish.forward(from: 0) : _eat.reverse();
        await end.orCancel.catchError((_) {});
      }
      if (results.first) onFinished?.call();
    } finally {
      _running = false;
      if (mounted) {
        _spin
          ..stop()
          ..value = 0;
        _eat.value = 0;
        _finish.value = 0;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.prepare != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: Opacity(
        opacity: enabled ? 1 : 0.5,
        child: InkWell(
          onTap: enabled ? _press : null,
          borderRadius: BorderRadius.circular(36),
          child: CustomPaint(
            size: const Size(double.infinity, 68),
            painter: _Painter(
              eat: _eat,
              spin: _spin,
              finish: _finish,
              label: widget.label,
              color: widget.color,
              style: Theme.of(context).textTheme.labelLarge!.copyWith(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
              scaler: MediaQuery.textScalerOf(context),
            ),
          ),
        ),
      ),
    );
  }
}

class _Painter extends CustomPainter {
  _Painter({
    required this.eat,
    required this.spin,
    required this.finish,
    required this.label,
    required this.color,
    required this.style,
    required this.scaler,
  }) : super(repaint: Listenable.merge([eat, spin, finish]));

  final Animation<double> eat, spin, finish;
  final String label;
  final Color color;
  final TextStyle style;
  final TextScaler scaler;

  static const _height = 52.0;
  static const _icon = 22.0;
  static const _gap = 10.0;

  // Caché del texto medido: label/estilo/escala no cambian durante una
  // animación (la misma instancia de _Painter pinta cada cuadro sin
  // reconstruirse, por el `repaint` de arriba), así que se arma una sola vez
  // por ancho en vez de volver a medir letra por letra en cada cuadro.
  double? _cachedWidth;
  late TextPainter _displayText;
  late double _fontScale;
  late List<TextPainter> _letterTexts;

  /// Avance de 0 a 1 de [t] dentro del tramo [from]..[to], suavizado.
  static double _part(double t, double from, double to) =>
      Curves.easeInOut.transform(((t - from) / (to - from)).clamp(0.0, 1.0));

  TextPainter _text(String value, double fontScale) => TextPainter(
    text: TextSpan(
      text: value,
      style: style.copyWith(fontSize: style.fontSize! * fontScale),
    ),
    textDirection: TextDirection.ltr,
    textScaler: scaler,
  )..layout();

  void _layoutFor(double width) {
    if (_cachedWidth == width) return;
    _cachedWidth = width;
    // Texto largo o letra grande: se reduce para que quepa.
    final room = width - _icon - _gap - 32;
    _fontScale = min(1.0, room / _text(label, 1).width);
    _displayText = _text(label, _fontScale);
    _letterTexts = [
      for (var i = 0; i < label.length; i++) _text(label[i], _fontScale),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    _layoutFor(size.width);
    final t = eat.value;
    final f = finish.value;
    final center = size.center(Offset.zero);

    final text = _displayText;
    final left = center.dx - (_icon + _gap + text.width) / 2;
    final textAt = Offset(left + _icon + _gap, center.dy - text.height / 2);

    final expand = _part(f, 0.6, 1);
    final collapsed = _part(t, 0.8, 1) * (1 - expand);
    final width = lerpDouble(size.width, _height, collapsed)!;
    final pill = RRect.fromRectAndRadius(
      Rect.fromCenter(center: center, width: width, height: _height),
      const Radius.circular(_height / 2),
    );
    canvas.drawShadow(Path()..addRRect(pill), Colors.black, 3, false);
    canvas.drawRRect(
      pill,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Color.lerp(color, Colors.white, 0.18)!,
            Color.lerp(color, Colors.black, 0.08)!,
          ],
        ).createShader(pill.outerRect),
    );

    // Aro: gira mientras se trabaja y se cierra al terminar.
    if (t == 1 && f < 0.8) {
      const arc = 1.7;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: _height / 2 + 5),
        spin.value * 2 * pi,
        lerpDouble(arc, 2 * pi, _part(f, 0, 0.35))!,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..strokeCap = StrokeCap.round
          ..color = color.withValues(alpha: 1 - _part(f, 0.6, 0.8)),
      );
    }

    final bin = Offset(
      lerpDouble(left, center.dx - _icon / 2, collapsed)!,
      center.dy - 12,
    );
    final mouth = bin + const Offset(_icon / 2, 5);

    // Cuántas letras ya cayeron: de ahí el nivel del bote.
    var landed = 0;
    if (t == 0) {
      text.paint(canvas, textAt);
    } else if (f > 0) {
      landed = label.length;
      // Única parte con opacidad que cambia cuadro a cuadro: se aplica con
      // una capa en vez de reconstruir el texto (ya cacheado) en cada una.
      canvas.saveLayer(
        textAt & text.size,
        Paint()..color = Colors.white.withValues(alpha: _part(f, 0.75, 1)),
      );
      text.paint(canvas, textAt);
      canvas.restore();
    } else {
      for (var i = 0; i < label.length; i++) {
        final start = 0.08 + i / label.length * 0.42;
        final p = Curves.easeIn.transform(((t - start) / 0.22).clamp(0.0, 1.0));
        if (p == 1) {
          landed++;
          continue;
        }
        final box = text.getBoxesForSelection(
          TextSelection(baseOffset: i, extentOffset: i + 1),
        );
        if (box.isEmpty) continue;
        final from = textAt + box.first.toRect().center;
        // Curva de Bézier: la letra salta por encima y cae en la boca.
        final over = Offset((from.dx + mouth.dx) / 2, center.dy - 54);
        final at =
            from * ((1 - p) * (1 - p)) +
            over * (2 * (1 - p) * p) +
            mouth * (p * p);
        final letter = _letterTexts[i];
        canvas.save();
        canvas.translate(at.dx, at.dy);
        canvas.rotate(-1.4 * p);
        canvas.scale(1 - 0.55 * p);
        letter.paint(canvas, Offset(-letter.width / 2, -letter.height / 2));
        canvas.restore();
      }
    }

    _paintBin(
      canvas,
      bin,
      lid: _part(t, 0, 0.12) - _part(t, 0.7, 0.8),
      level: landed / max(1, label.length) * (1 - _part(f, 0.1, 0.45)),
    );
  }

  void _paintBin(
    Canvas canvas,
    Offset at, {
    required double lid,
    required double level,
  }) {
    final stroke = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..color = Colors.white;
    final body = Path()
      ..moveTo(4, 7)
      ..lineTo(5.6, 21)
      ..quadraticBezierTo(6, 23, 8, 23)
      ..lineTo(14, 23)
      ..quadraticBezierTo(16, 23, 16.4, 21)
      ..lineTo(18, 7);

    canvas.save();
    canvas.translate(at.dx, at.dy);
    // El bote se inclina un poco mientras traga.
    canvas.translate(11, 23);
    canvas.rotate(0.14 * lid);
    canvas.translate(-11, -23);

    if (level > 0) {
      canvas.save();
      canvas.clipPath(Path.from(body)..close());
      canvas.drawRect(
        Rect.fromLTRB(0, 23 - 16 * level, _icon, 23),
        Paint()..color = Colors.white,
      );
      canvas.restore();
    }
    canvas.drawPath(body, stroke);

    // La tapa gira sobre su borde izquierdo.
    canvas.translate(3, 5 - 1.5 * lid);
    canvas.rotate(-0.65 * lid);
    canvas.translate(-3, -5);
    canvas.drawLine(const Offset(2, 5), const Offset(20, 5), stroke);
    canvas.drawPath(
      Path()
        ..moveTo(8, 5)
        ..lineTo(8.6, 2.4)
        ..lineTo(13.4, 2.4)
        ..lineTo(14, 5),
      stroke,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Painter old) =>
      old.label != label ||
      old.color != color ||
      old.style != style ||
      old.scaler != scaler;
}
