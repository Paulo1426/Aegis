import 'package:flutter/material.dart';

import '../theme/palais_theme.dart';
import 'device_list_screen.dart';
import 'file_cleaner_screen.dart';
import 'optimizer_screen.dart';
import 'settings_screen.dart';
import '../widgets/arch_linework.dart';
import '../widgets/liquid_glass/liquid_background.dart';
import '../widgets/liquid_glass/liquid_glass_card.dart';

/// Punto de entrada: elegir entre los módulos del proyecto. El centro queda
/// para la marca (con una animación); los módulos van compactos abajo, y
/// debajo de todo, un inicio de sesión opcional (no hace falta para usar
/// la app).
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
                    const Spacer(),
                    IconButton(
                      tooltip: 'Tema',
                      icon: const Icon(Icons.settings_outlined),
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const SettingsScreen(),
                        ),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // El arco gótico es del tema oscuro "catedral": en el
                      // claro ("editorial") no pega con ese lenguaje visual.
                      if (Theme.of(context).brightness == Brightness.dark)
                        Positioned.fill(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: ArchLinework(color: PalaisTheme.teal),
                          ),
                        ),
                      const _AnimatedBrand(),
                    ],
                  ),
                ),
                _ModuleCard(
                  icon: Icons.wifi_find,
                  blobColor: PalaisTheme.teal,
                  title: 'ADMINISTRAR WIFI',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const DeviceListScreen()),
                  ),
                ),
                const SizedBox(height: 12),
                _ModuleCard(
                  icon: Icons.speed,
                  blobColor: PalaisTheme.brown,
                  title: 'OPTIMIZADOR',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const OptimizerScreen()),
                  ),
                ),
                const SizedBox(height: 12),
                _ModuleCard(
                  icon: Icons.cleaning_services,
                  blobColor: PalaisTheme.silver,
                  title: 'ALMACENAMIENTO',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const FileCleanerScreen(),
                    ),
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

/// Lo único "vivo" en pantalla: un brillo que respira detrás del escudo,
/// para que el centro (ya libre al bajar las tarjetas) no quede vacío.
class _AnimatedBrand extends StatefulWidget {
  const _AnimatedBrand();

  @override
  State<_AnimatedBrand> createState() => _AnimatedBrandState();
}

class _AnimatedBrandState extends State<_AnimatedBrand>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = Curves.easeInOut.transform(_controller.value);
            return Container(
              width: 140 + 24 * t,
              height: 140 + 24 * t,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: PalaisTheme.teal.withValues(alpha: 0.10 + 0.08 * t),
              ),
              child: child,
            );
          },
          child: ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: Image.asset(
              'assets/aegis_logo.png',
              width: 96,
              height: 96,
              excludeFromSemantics: true,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Builder(
          builder: (context) {
            final oscuro = Theme.of(context).brightness == Brightness.dark;
            return Text(
              'Protege, optimiza y limpia tu equipo',
              textAlign: TextAlign.center,
              style: TextStyle(
                // El tema oscuro tiene firma cursiva; el claro no define una,
                // así que ahí basta con una itálica serif discreta.
                fontFamily: oscuro
                    ? PalaisTheme.signatureFont
                    : PalaisTheme.displayClaro,
                fontStyle: oscuro ? null : FontStyle.italic,
                fontSize: oscuro ? 26 : 22,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            );
          },
        ),
      ],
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
  final VoidCallback onTap;

  const _ModuleCard({
    required this.icon,
    required this.blobColor,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return LiquidGlassCard(
      tintColor: blobColor,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: blobColor.withValues(alpha: 0.35),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: PalaisTheme.teal, size: 22),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: PalaisTheme.teal.withValues(alpha: 0.6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
