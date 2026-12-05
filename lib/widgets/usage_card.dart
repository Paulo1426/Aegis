import 'package:flutter/material.dart';

import '../services/device_usage.dart';
import '../theme/palais_theme.dart';
import 'liquid_glass/liquid_glass_card.dart';

/// Barras de RAM (usada / disponible) y almacenamiento (usado / caché / libre).
class UsageCard extends StatelessWidget {
  const UsageCard({super.key, required this.usage, required this.onAllowCache});

  final DeviceUsage usage;
  final VoidCallback onAllowCache;

  @override
  Widget build(BuildContext context) {
    const ramGb = 1024 * 1024 * 1024;
    // El almacenamiento se anuncia en GB decimales, como en la caja del equipo.
    const diskGb = 1000 * 1000 * 1000;
    return LiquidGlassCard(
      blur: 0,
      borderRadius: 16,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Bar(
            title: 'RAM',
            total: usage.ramTotal,
            unit: ramGb,
            parts: [
              ('Usada', usage.ramUsed, PalaisTheme.deepIndigo),
              ('Disponible', usage.ramAvailable, PalaisTheme.mintSage),
            ],
          ),
          const SizedBox(height: 16),
          _Bar(
            title: 'Almacenamiento',
            total: usage.storageTotal,
            unit: diskGb,
            parts: [
              ('Usado', usage.storageUsed, PalaisTheme.deepIndigo),
              if (usage.cache != null)
                ('Caché', usage.cacheShown, PalaisTheme.burntOrange),
              ('Disponible', usage.storageFree, PalaisTheme.mintSage),
            ],
          ),
          if (usage.cache == null && usage.cacheSupported)
            TextButton.icon(
              onPressed: onAllowCache,
              icon: const Icon(Icons.lock_open),
              label: const Text('Permitir ver la caché'),
            ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.title,
    required this.total,
    required this.unit,
    required this.parts,
  });

  final String title;
  final int total;
  final int unit;
  final List<(String, int, Color)> parts;

  String _gb(int bytes) => '${(bytes / unit).toStringAsFixed(1)} GB';

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$title · ${_gb(total)}',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 16,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (_, bytes, color) in parts)
                  if (bytes > 0 && total > 0)
                    Expanded(
                      // Mínimo 5/1000: una porción chica igual debe verse.
                      flex: (bytes / total * 1000).round().clamp(5, 1000),
                      child: ColoredBox(color: color),
                    ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 12,
          runSpacing: 4,
          children: [
            for (final (label, bytes, color) in parts)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.circle, size: 12, color: color),
                  const SizedBox(width: 4),
                  Text('$label ${_gb(bytes)}'),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
