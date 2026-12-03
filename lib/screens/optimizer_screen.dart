import 'package:flutter/material.dart';
import 'package:installed_apps/installed_apps.dart';

import '../services/optimizer_actions.dart';
import '../services/shizuku_service.dart';

/// Pantalla del Módulo 2 (ver ESPECIFICACION.md). Primera versión: lista de
/// apps instaladas, estado de Shizuku, liberar RAM, vaciar caché, desinstalar.
class OptimizerScreen extends StatefulWidget {
  const OptimizerScreen({super.key});

  @override
  State<OptimizerScreen> createState() => _OptimizerScreenState();
}

class _OptimizerScreenState extends State<OptimizerScreen> {
  final _actions = OptimizerActions(ShizukuService());

  ShizukuStatus _status = ShizukuStatus.notRunning;
  List<AppInfo> _apps = const [];
  bool _loading = true;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final status = await _actions.shizukuStatus();
    final apps = await InstalledApps.getInstalledApps(
      excludeSystemApps: false,
      excludeNonLaunchableApps: false,
    );
    apps.sort((a, b) => a.name.compareTo(b.name));
    if (!mounted) return;
    setState(() {
      _status = status;
      _apps = apps;
      _loading = false;
    });
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _run(Future<OptimizerResult> Function() action) async {
    setState(() => _busy = true);
    try {
      final result = await action();
      _toast(result.message);
      if (result.outcome == OptimizerOutcome.needsShizuku) {
        _toast('Activa Shizuku arriba para esta función.');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
      _load();
    }
  }

  Future<void> _activateShizuku() async {
    setState(() => _busy = true);
    final status = await _actions.shizuku.requestPermission();
    setState(() {
      _status = status;
      _busy = false;
    });
    if (status == ShizukuStatus.notRunning) {
      _toast(
          'Shizuku no está corriendo: activa depuración inalámbrica y empareja Shizuku primero.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Optimizador')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _ShizukuBanner(
                  status: _status,
                  busy: _busy,
                  onActivate: _activateShizuku,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          icon: const Icon(Icons.memory),
                          label: const Text('Liberar RAM'),
                          onPressed: _busy
                              ? null
                              : () => _run(() => _actions.freeRam(
                                  _apps.map((a) => a.packageName).toList())),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton.icon(
                          icon: const Icon(Icons.cleaning_services),
                          label: const Text('Vaciar caché (todas)'),
                          onPressed:
                              _busy ? null : () => _run(_actions.clearAllCaches),
                        ),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Expanded(
                  child: ListView.builder(
                    itemCount: _apps.length,
                    itemBuilder: (context, i) {
                      final app = _apps[i];
                      return ListTile(
                        title: Text(app.name),
                        subtitle: Text(app.packageName),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Abrir caché de esta app en Ajustes',
                              icon: const Icon(Icons.delete_sweep_outlined),
                              onPressed: _busy
                                  ? null
                                  : () => _actions
                                      .openCacheSettingsFor(app.packageName),
                            ),
                            IconButton(
                              tooltip: 'Desinstalar',
                              icon: const Icon(Icons.delete_outline),
                              onPressed: _busy
                                  ? null
                                  : () => _run(() =>
                                      _actions.uninstallApp(app.packageName)),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}

class _ShizukuBanner extends StatelessWidget {
  final ShizukuStatus status;
  final bool busy;
  final VoidCallback onActivate;

  const _ShizukuBanner({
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
