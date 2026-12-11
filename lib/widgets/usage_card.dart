import 'package:flutter/material.dart';

import 'liquid_glass/liquid_glass_card.dart';

/// Barra repartida en porciones, con el total y cada parte escritos.
class UsageCard extends StatelessWidget {
  const UsageCard({
    super.key,
    required this.title,
    required this.total,
    required this.parts,
    required this.format,
    this.header,
  });

  final String title;
  final int total;
  final List<(String, int, Color)> parts;
  final String Function(int value) format;

  /// Reemplaza "título · total" cuando ese número no dice nada por sí solo
  /// (p. ej. la batería, donde importa el período, no el 100%).
  final String? header;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassCard(
      blur: 0,
      borderRadius: 16,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      padding: const EdgeInsets.all(16),
      child: _content(),
    );
  }

  Widget _content() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          header ?? '$title · ${format(total)}',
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
                  Text('$label ${format(bytes)}'),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
