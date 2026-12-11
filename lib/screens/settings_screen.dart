import 'package:flutter/material.dart';

import '../services/theme_mode_service.dart';
import '../widgets/liquid_glass/liquid_background.dart';
import '../widgets/liquid_glass/liquid_glass_card.dart';

/// Elegir tema: claro, oscuro o el que tenga el sistema.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LiquidBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text('Ajustes')),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: LiquidGlassCard(
              child: ValueListenableBuilder<ThemeMode>(
                valueListenable: themeModeNotifier,
                builder: (context, mode, _) => RadioGroup<ThemeMode>(
                  groupValue: mode,
                  onChanged: (v) => setThemeMode(v!),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (final (value, label) in const [
                        (ThemeMode.system, 'Predeterminado del sistema'),
                        (ThemeMode.light, 'Claro'),
                        (ThemeMode.dark, 'Oscuro'),
                      ])
                        RadioListTile<ThemeMode>(
                          title: Text(label),
                          value: value,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
