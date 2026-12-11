import 'package:flutter/material.dart';

import '../theme/palais_theme.dart';
import 'device_list_screen.dart';
import 'file_cleaner_screen.dart';
import 'optimizer_screen.dart';
import '../widgets/liquid_glass/liquid_background.dart';
import '../widgets/liquid_glass/liquid_glass_card.dart';

/// Punto de entrada: elegir entre los módulos del proyecto. Las tres
/// tarjetas se reparten toda la pantalla; abajo, un inicio de sesión
/// opcional (no hace falta para usar la app).
class HomeMenuScreen extends StatelessWidget {
  const HomeMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LiquidBackground(
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
            child: Column(
              children: [
                Row(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Image.asset(
                        'assets/aegis_logo.png',
                        width: 56,
                        height: 56,
                        // El nombre se lee en el texto de al lado.
                        excludeFromSemantics: true,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Text(
                      'AEGIS',
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Expanded(
                  child: Column(
                    children: [
                      Expanded(
                        child: _ModuleCard(
                          icon: Icons.wifi_find,
                          blobColor: PalaisTheme.teal,
                          title: 'ESCANEO DE RED',
                          subtitle:
                              'Barre la WiFi actual: nombre, IP y SO estimado de cada equipo conectado.',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const DeviceListScreen(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: _ModuleCard(
                          icon: Icons.speed,
                          blobColor: PalaisTheme.brown,
                          title: 'OPTIMIZADOR',
                          subtitle:
                              'Cerrar apps, borrar caché y ahorro de batería.',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const OptimizerScreen(),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: _ModuleCard(
                          icon: Icons.cleaning_services,
                          blobColor: PalaisTheme.silver,
                          title: 'LIMPIADOR DE ARCHIVOS',
                          subtitle:
                              'Qué ocupa tu almacenamiento y fotos/videos duplicados o grandes para borrar.',
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const FileCleanerScreen(),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const _SignInRow(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Entrar es opcional: no bloquea nada de lo de arriba.
class _SignInRow extends StatelessWidget {
  const _SignInRow();

  void _comingSoon(BuildContext context) => ScaffoldMessenger.of(
    context,
  ).showSnackBar(const SnackBar(content: Text('Disponible pronto.')));

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        TextButton.icon(
          onPressed: () => _comingSoon(context),
          icon: const Icon(Icons.g_mobiledata, size: 28),
          label: const Text('Google'),
        ),
        const SizedBox(width: 8),
        TextButton.icon(
          onPressed: () => _comingSoon(context),
          icon: const Icon(Icons.mail_outline),
          label: const Text('Correo'),
        ),
      ],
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
          // Scroll en vez de desbordar si la tarjeta queda baja (pantallas
          // chicas, apaisado, varias ventanas o letra grande).
          child: SingleChildScrollView(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: blobColor.withValues(alpha: 0.35),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: PalaisTheme.teal, size: 26),
                ),
                const SizedBox(height: 12),
                Text(title, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: PalaisTheme.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
