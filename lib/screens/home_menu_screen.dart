import 'package:flutter/material.dart';

import 'device_list_screen.dart';
import 'optimizer_screen.dart';

/// Punto de entrada: elegir entre los dos módulos del proyecto.
class HomeMenuScreen extends StatelessWidget {
  const HomeMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Aegis')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            FilledButton.icon(
              icon: const Icon(Icons.wifi_find),
              label: const Text('Módulo 1: Escaneo de red'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const DeviceListScreen()),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              icon: const Icon(Icons.speed),
              label: const Text('Módulo 2: Optimizador'),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const OptimizerScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
