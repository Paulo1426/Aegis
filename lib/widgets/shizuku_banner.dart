import 'package:flutter/material.dart';

import '../services/shizuku_service.dart';

/// Banner de estado de Shizuku, compartido entre OptimizerScreen y
/// PowerSavingScreen para no duplicarlo.
class ShizukuBanner extends StatelessWidget {
  final ShizukuStatus status;
  final bool busy;
  final VoidCallback onActivate;

  const ShizukuBanner({
    super.key,
    required this.status,
    required this.busy,
    required this.onActivate,
  });

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      ShizukuStatus.granted => ('Shizuku activo: acciones automáticas', Colors.green),
      ShizukuStatus.denied => ('Shizuku corriendo, falta autorizar', Colors.orange),
      ShizukuStatus.notRunning => (
          'Sin Shizuku: cada acción pedirá confirmación manual',
          Colors.grey
        ),
    };
    return Material(
      color: color.withValues(alpha: 0.12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            Icon(Icons.security, color: color),
            const SizedBox(width: 8),
            Expanded(child: Text(label)),
            if (status != ShizukuStatus.granted)
              TextButton(
                onPressed: busy ? null : onActivate,
                child: const Text('Activar'),
              ),
          ],
        ),
      ),
    );
  }
}
