import 'package:flutter/material.dart';

import '../theme/palais_theme.dart';
import 'device_list_screen.dart';
import 'file_cleaner_screen.dart';
import 'optimizer_screen.dart';
import '../widgets/liquid_glass/liquid_background.dart';
import '../widgets/liquid_glass/liquid_glass_card.dart';

/// Punto de entrada: elegir entre los dos módulos del proyecto.
class HomeMenuScreen extends StatelessWidget {
  const HomeMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LiquidBackground(
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
            children: [
              Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.asset(
                      'assets/aegis_logo.png',
                      width: 72,
                      height: 72,
                      // El nombre se lee en el texto de al lado.
                      excludeFromSemantics: true,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PROYECTO',
                        style: TextStyle(
                          letterSpacing: 4,
                          fontWeight: FontWeight.w600,
                          color: PalaisTheme.burntOrange,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'AEGIS',
                        style: Theme.of(context).textTheme.headlineLarge,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 32),
              _ModuleCard(
                icon: Icons.wifi_find,
                blobColor: PalaisTheme.skyBlue,
                title: 'ESCANEO DE RED',
                subtitle:
                    'Barre la WiFi actual: nombre, IP y SO estimado de cada equipo conectado.',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const DeviceListScreen()),
                ),
              ),
              const SizedBox(height: 16),
              _ModuleCard(
                icon: Icons.speed,
                blobColor: PalaisTheme.honeyGold,
                title: 'OPTIMIZADOR',
                subtitle: 'Cerrar apps, borrar caché y ahorro de batería.',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const OptimizerScreen()),
                ),
              ),
              const SizedBox(height: 16),
              _ModuleCard(
                icon: Icons.cleaning_services,
                blobColor: PalaisTheme.mintSage,
                title: 'LIMPIADOR DE ARCHIVOS',
                subtitle:
                    'Qué ocupa tu almacenamiento y fotos/videos duplicados o grandes para borrar.',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const FileCleanerScreen()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModuleCard extends StatelessWidget {
  final IconData icon;
  final Color blobColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ModuleCard({
    required this.icon,
    required this.blobColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return LiquidGlassCard(
      tintColor: blobColor,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: blobColor.withValues(alpha: 0.35),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: PalaisTheme.deepIndigo),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: PalaisTheme.inkBlack,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: PalaisTheme.deepIndigo),
            ],
          ),
        ),
      ),
    );
  }
}
