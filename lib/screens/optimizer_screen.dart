import 'package:flutter/material.dart';
import 'package:installed_apps/installed_apps.dart';

import '../services/device_usage.dart';
import '../services/optimizer_actions.dart';
import '../services/shizuku_service.dart';
import '../widgets/shizuku_banner.dart';
import '../widgets/usage_card.dart';
import 'power_saving_screen.dart';
import '../widgets/liquid_glass/liquid_background.dart';
import '../widgets/liquid_glass/liquid_glass_card.dart';

/// Pantalla del Módulo 2 (ver ESPECIFICACION.md). Primera versión: lista de
/// apps instaladas, estado de Shizuku, liberar RAM, vaciar caché, desactivar apps.
class OptimizerScreen extends StatefulWidget {
  const OptimizerScreen({super.key});

  @override
  State<OptimizerScreen> createState() => _OptimizerScreenState();
}

class _OptimizerScreenState extends State<OptimizerScreen> {
  final _actions = OptimizerActions(ShizukuService());

  ShizukuStatus _status = ShizukuStatus.notRunning;
  List<AppInfo> _apps = const [];
  Set<String> _disabled = const {};
  DeviceUsage? _usage;
  bool _loading = true;
  bool _busy = false;

  // Al volver de Shizuku o de Ajustes, refresca la lista.
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _load);
    _load();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _loadUsage() async {
    try {
      final usage = await loadDeviceUsage();
      if (mounted) setState(() => _usage = usage);
    } catch (e) {
      _toast('No se pudo leer el uso del equipo: $e');
    }
  }

  Future<void> _allowCache() async {
    try {
      await openUsageAccess();
    } catch (e) {
      _toast('Abre Ajustes > Acceso a datos de uso y activa esta app.');
    }
  }

  Future<void> _load() async {
    _loadUsage();
    final status = await _actions.shizukuStatus();
    // excludeSystemApps:false para no perder Maps/YouTube/Mensajes (son
    // "system" en muchos equipos); excludeNonLaunchableApps:true (default)
    // para no listar componentes internos sin ícono (navbar, accesibilidad,
    // etc.) que no son bloatware real — se vieron en una prueba en celular.
    final apps = await InstalledApps.getInstalledApps(excludeSystemApps: false);
    var disabled = <String>{};
    if (status == ShizukuStatus.granted) {
      try {
        disabled = await _actions.disabledPackages();
        // Una app desactivada deja de ser "lanzable" y saldría de la lista:
        // se pide aparte para poder reactivarla.
        final listed = apps.map((a) => a.packageName).toSet();
        apps.addAll(
          await InstalledApps.getInstalledApps(
            excludeSystemApps: false,
            excludeNonLaunchableApps: false,
            packageNames: disabled.difference(listed).toList(),
          ),
        );
      } catch (e) {
        _toast('No se pudo leer las apps desactivadas: $e');
      }
    }
    // Desactivadas primero, para encontrarlas y reactivarlas.
    int rank(AppInfo a) => disabled.contains(a.packageName) ? 0 : 1;
    apps.sort((a, b) {
      final byState = rank(a) - rank(b);
      return byState != 0 ? byState : a.name.compareTo(b.name);
    });
    if (!mounted) return;
    setState(() {
      _status = status;
      _disabled = disabled;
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
    } catch (e) {
      _toast('Falló: $e');
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _load();
      }
    }
  }

  /// Pide el permiso de Shizuku si falta y recién ahí cambia el estado.
  Future<void> _setEnabled(AppInfo app, bool enabled) async {
    var status = await _actions.shizukuStatus();
    if (status == ShizukuStatus.denied) {
      status = await _actions.shizuku.requestPermission();
    }
    if (!mounted) return;
    setState(() => _status = status);
    if (status != ShizukuStatus.granted) {
      final openSettings = await _ask(
        'Faltan permisos',
        'Para desactivar apps desde aquí:\n'
            '1. Instala la app Shizuku.\n'
            '2. Activa las opciones de desarrollador y la depuración inalámbrica.\n'
            '3. Inicia el servicio dentro de Shizuku.\n'
            '4. Vuelve y autoriza a esta app.\n\n'
            'Sin Shizuku puedes intentarlo en la ficha de la app: Android solo '
            'ofrece "Desactivar" en apps preinstaladas.',
        'Abrir ficha',
      );
      if (openSettings) _actions.openAppInfo(app.packageName);
      return;
    }
    if (!enabled &&
        !await _ask(
          '¿Desactivar ${app.name}?',
          '${app.packageName}\n\nDejará de funcionar hasta que la actives de '
              'nuevo. No se borran sus datos.',
          'Desactivar',
        )) {
      return;
    }
    if (!mounted) return;
    await _run(() => _actions.setAppEnabled(app.packageName, enabled: enabled));
  }

  Future<bool> _ask(String title, String message, String action) async {
    if (!mounted) return false;
    final answer = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(child: Text(message)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return answer ?? false;
  }

  /// Con Shizuku vacía todo de una vez; sin él usa accesibilidad, app por app.
  Future<void> _clearCaches() async {
    try {
      if (await _actions.shizukuStatus() == ShizukuStatus.granted) {
        await _run(_actions.clearAllCaches);
        return;
      }
      if (!await _actions.autoCleanReady()) {
        if (await _ask(
          'Activar accesibilidad',
          'Para borrar la caché sin Shizuku, activa "Aegis: borrar caché" en '
              'Ajustes > Accesibilidad (Apps instaladas).\n\n'
              'Ese permiso deja a una app ver la pantalla y pulsar botones. '
              'Aquí solo se usa en Ajustes, para pulsar "Borrar caché" cuando '
              'tú lo pides. Puedes desactivarlo al terminar.',
          'Abrir accesibilidad',
        )) {
          await _actions.openAccessibilitySettings();
        }
        return;
      }
      if (!await _ask(
        'Borrar caché app por app',
        'Se abrirá Ajustes varias veces. No toques la pantalla mientras '
            'trabaja. Para detenerlo, pulsa Inicio.\n\nNo se borran datos.',
        'Empezar',
      )) {
        return;
      }
      if (!mounted) return;
      await _run(
        () =>
            _actions.autoClearCaches(_apps.map((a) => a.packageName).toList()),
      );
    } catch (e) {
      _toast('Falló: $e');
    }
  }

  Future<void> _activateShizuku() async {
    setState(() => _busy = true);
    final status = await _actions.shizuku.requestPermission();
    if (!mounted) return;
    setState(() {
      _status = status;
      _busy = false;
    });
    if (status == ShizukuStatus.notRunning) {
      _toast(
        'Shizuku no está corriendo: activa depuración inalámbrica y empareja Shizuku primero.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return LiquidBackground(
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Optimizador'),
          actions: [
            IconButton(
              tooltip: 'Ahorro de energía',
              icon: const Icon(Icons.battery_saver),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const PowerSavingScreen()),
              ),
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  if (_busy) const LinearProgressIndicator(),
                  Expanded(
                    child: ListView.builder(
                      itemCount: _apps.length + 1,
                      itemBuilder: (context, i) {
                        if (i == 0) {
                          return Column(
                            children: [
                              ShizukuBanner(
                                status: _status,
                                busy: _busy,
                                onActivate: _activateShizuku,
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: FilledButton.icon(
                                        icon: const Icon(Icons.memory),
                                        label: const Text('Liberar RAM'),
                                        onPressed: _busy
                                            ? null
                                            : () => _run(
                                                () => _actions.freeRam(
                                                  _apps
                                                      .map((a) => a.packageName)
                                                      .where(
                                                        (p) => !_disabled
                                                            .contains(p),
                                                      )
                                                      .toList(),
                                                ),
                                              ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: FilledButton.icon(
                                        icon: const Icon(
                                          Icons.cleaning_services,
                                        ),
                                        label: const Text(
                                          'Vaciar caché (todas)',
                                        ),
                                        onPressed: _busy ? null : _clearCaches,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (_usage != null)
                                UsageCard(
                                  usage: _usage!,
                                  onAllowCache: _allowCache,
                                ),
                            ],
                          );
                        }
                        final app = _apps[i - 1];
                        final disabled = _disabled.contains(app.packageName);
                        return LiquidGlassCard(
                          blur: 0,
                          borderRadius: 16,
                          margin: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: ListTile(
                            title: Text(app.name),
                            subtitle: Text(
                              disabled
                                  ? 'Desactivada · ${app.packageName}'
                                  : app.packageName,
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: 'Abrir caché de esta app en Ajustes',
                                  icon: const Icon(Icons.delete_sweep_outlined),
                                  onPressed: _busy
                                      ? null
                                      : () => _actions.openAppInfo(
                                          app.packageName,
                                        ),
                                ),
                                IconButton(
                                  tooltip: disabled ? 'Activar' : 'Desactivar',
                                  icon: Icon(
                                    disabled
                                        ? Icons.play_circle_outline
                                        : Icons.block,
                                  ),
                                  onPressed: _busy
                                      ? null
                                      : () => _setEnabled(app, disabled),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
