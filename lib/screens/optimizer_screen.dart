import 'dart:math';

import 'package:flutter/material.dart';
import 'package:installed_apps/installed_apps.dart';

import '../services/battery_usage.dart';
import '../services/device_usage.dart';
import '../services/optimizer_actions.dart';
import '../theme/palais_theme.dart';
import '../widgets/delete_button.dart';
import '../widgets/liquid_glass/liquid_background.dart';
import '../widgets/liquid_glass/liquid_glass_bottom_nav.dart';
import '../widgets/liquid_glass/liquid_glass_card.dart';
import '../widgets/usage_card.dart';

// Posiciones en la barra de abajo.
const _ram = 0, _cache = 1, _battery = 2;

// Color de la gota en cada pestaña; sus botones usan el mismo.
// Propios y vivos: no cambian con el tema del resto de la app.
// RAM: sage; Caché: terracota; Batería: pizarra violeta — misma paleta
// "catedral" del resto de la app; los tres son oscuros a propósito (el botón
// de cada pestaña lleva texto blanco encima, y el oro de la paleta es solo
// para metadatos, no para rellenar botones).
const _colors = [Color(0xFF456859), Color(0xFF7A4B3A), Color(0xFF3F455F)];

/// Módulo 2 (ver ESPECIFICACION.md): RAM, caché y batería, elegidas en la barra
/// de abajo. El gráfico y los botones quedan fijos; solo se desliza la lista.
class OptimizerScreen extends StatefulWidget {
  const OptimizerScreen({super.key});

  @override
  State<OptimizerScreen> createState() => _OptimizerScreenState();
}

class _OptimizerScreenState extends State<OptimizerScreen> {
  final _actions = const OptimizerActions();

  int _tab = _ram;
  List<AppInfo> _apps = const [];
  DeviceUsage? _usage;
  // Apps abiertas, y las marcadas para cerrar.
  Set<String> _running = const {};
  final Set<String> _selected = {};
  // Una carga vieja que termina tarde no pisa a la nueva.
  int _loadId = 0;
  // Por paquete; null sin "Acceso a datos de uso".
  Map<String, int>? _cacheByApp;
  Map<String, int>? _times;
  PowerSavingLevel _level = PowerSavingLevel.partial;
  bool _loading = true;
  bool _reading = true;
  bool _busy = false;

  // Al volver de Ajustes, refresca todo.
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

  Future<void> _load() async {
    final id = ++_loadId;
    // excludeSystemApps:false para no perder Maps/YouTube/Mensajes (son
    // "system" en muchos equipos); excludeNonLaunchableApps:true (default)
    // para no listar componentes internos sin ícono (navbar, accesibilidad,
    // etc.) que no son bloatware real — se vieron en una prueba en celular.
    final apps = await InstalledApps.getInstalledApps(
      excludeSystemApps: false,
      withIcon: true,
    );
    if (!mounted || id != _loadId) return;
    setState(() {
      _apps = apps;
      _loading = false;
      _reading = true;
    });
    final packages = apps.map((a) => a.packageName).toList();
    await Future.wait([
      _read('el uso del equipo', loadDeviceUsage, (v) => _usage = v),
      _read('las apps abiertas', () => loadRunningApps(packages), (v) {
        _running = v;
        _selected.retainAll(v);
      }),
      _read(
        'la caché por app',
        () => loadAppCaches(packages),
        (v) => _cacheByApp = v,
      ),
      _read('el consumo', loadForegroundTimes, (v) => _times = v),
    ]);
    if (mounted && id == _loadId) setState(() => _reading = false);
  }

  Future<void> _read<T>(
    String what,
    Future<T> Function() load,
    void Function(T value) save,
  ) async {
    try {
      final value = await load();
      if (mounted) setState(() => save(value));
    } catch (e) {
      _toast('No se pudo leer $what: $e');
    }
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  /// Ejecuta [action], muestra su mensaje y recarga; común a los tres
  /// botones de acción (RAM, caché y batería), así ninguno se puede disparar
  /// dos veces a la vez ni se pasa por alto si otro está en curso.
  Future<bool> _run(
    Future<(String message, bool done)> Function() action,
  ) async {
    setState(() => _busy = true);
    try {
      final (message, done) = await action();
      _toast(message);
      return done;
    } catch (e) {
      _toast('Falló: $e');
      return false;
    } finally {
      if (mounted) {
        setState(() => _busy = false);
        _load();
      }
    }
  }

  /// Comprueba accesibilidad y confirma con el usuario antes de un recorrido
  /// por Ajustes; común a "Liberar RAM" y "Vaciar caché".
  Future<bool> _confirmAccessible(
    String title,
    String message,
    String action,
  ) async {
    try {
      if (!await _accessibilityReady()) return false;
      return await _ask(title, message, action);
    } catch (e) {
      _toast('Falló: $e');
      return false;
    }
  }

  /// Confirma y devuelve el cierre de las apps marcadas, o de todas las
  /// abiertas si no se marcó ninguna.
  Future<Work?> _freeRam() async {
    final packages = _selected.isEmpty
        ? _apps.where(_listed).map((a) => a.packageName).toList()
        : _selected.toList();
    if (packages.isEmpty) {
      _toast('No hay apps abiertas para cerrar.');
      return null;
    }
    if (!await _confirmAccessible(
      'Cerrar ${packages.length} app(s)',
      'Se abrirá Ajustes varias veces. No toques la pantalla mientras '
          'trabaja. Para detenerlo, pulsa Inicio.\n\nUna app cerrada así '
          'deja de avisar (mensajes, alarmas) hasta que la vuelvas a abrir.',
      'Cerrar',
    )) {
      return null;
    }
    return () => _run(() async {
      final count = await _actions.forceStop(packages);
      return (
        count == 0
            ? 'Esas apps ya estaban cerradas.'
            : 'Cerrando $count app(s)…',
        count > 0,
      );
    });
  }

  /// Apps usadas en las últimas 6 h que el nivel elegido no deja libres.
  bool _shouldRestrict(AppInfo app) =>
      (_times?[app.packageName] ?? 0) > 0 &&
      !_level.exemptCategories.contains(app.category);

  Future<String> _applySaving() async {
    if (_level != PowerSavingLevel.off &&
        (await loadDeviceUsage()).canCloseApps) {
      await _actions.closeBackgroundApps(
        _apps.where(_shouldRestrict).map((a) => a.packageName).toList(),
      );
    }
    await _actions.openBatterySaver();
    return _level == PowerSavingLevel.off
        ? 'Desactiva "Ahorro de batería" en Ajustes.'
        : 'Activa "Ahorro de batería" en Ajustes. En la lista están marcadas '
              'las apps que conviene restringir.';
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

  /// Si el servicio de accesibilidad está apagado, ofrece activarlo.
  Future<bool> _accessibilityReady() async {
    if (await _actions.autoCleanReady()) return true;
    if (await _ask(
      'Activar accesibilidad',
      'Para borrar caché o cerrar apps, activa "Aegis: limpieza" en Ajustes > '
          'Accesibilidad (Apps instaladas).\n\n'
          'Ese permiso deja a una app ver la pantalla y pulsar botones. Aquí '
          'solo se usa en Ajustes, para "Borrar caché" y "Forzar detención" '
          'cuando tú lo pides. Puedes desactivarlo al terminar.',
      'Abrir accesibilidad',
    )) {
      await _actions.openAccessibilitySettings();
    }
    return false;
  }

  /// Confirma y devuelve el borrado de caché app por app.
  Future<Work?> _clearCaches() async {
    if (!await _confirmAccessible(
      'Borrar caché app por app',
      'Se abrirá Ajustes varias veces. No toques la pantalla mientras '
          'trabaja. Para detenerlo, pulsa Inicio.\n\nNo se borran datos.',
      'Empezar',
    )) {
      return null;
    }
    return () => _run(() async {
      final count = await _actions.autoClearCaches(
        _apps.map((a) => a.packageName).toList(),
      );
      return (
        count == 0
            ? 'Ninguna app tiene caché que valga la pena borrar.'
            : 'Borrando la caché de $count app(s)…',
        count > 0,
      );
    });
  }

  /// Bytes de caché o tiempo en pantalla; Android no da la RAM de otras apps.
  Map<String, int>? get _values => switch (_tab) {
    _cache => _cacheByApp,
    _battery => _times,
    _ => null,
  };

  /// En RAM solo las abiertas; en caché solo las que tienen algo que borrar.
  bool _listed(AppInfo app) => switch (_tab) {
    _ram => _running.contains(app.packageName),
    // 1 MB: el mismo mínimo que usa la limpieza (MainActivity.withCache).
    _cache =>
      _cacheByApp == null || (_cacheByApp![app.packageName] ?? 0) > 1000000,
    _ => true,
  };

  List<AppInfo> _sortedApps() {
    final values = _values;
    return _apps.where(_listed).toList()..sort((a, b) {
      final byValue =
          (values?[b.packageName] ?? 0) - (values?[a.packageName] ?? 0);
      return byValue != 0 ? byValue : a.name.compareTo(b.name);
    });
  }

  // Caché total: no la da "usage" (recorrer todas las apps instaladas ahí
  // tardaba mucho y bloqueaba también RAM/batería); se saca de la misma
  // suma que ya llega aparte, en paralelo, por app (ver _load).
  int? get _totalCache => _cacheByApp?.values.fold<int>(0, (sum, v) => sum + v);

  Widget _chart(DeviceUsage usage) {
    const gib = 1024 * 1024 * 1024;
    // El almacenamiento se anuncia en GB decimales, como en la caja del equipo.
    const gb = 1000 * 1000 * 1000;
    final split = splitCache(
      total: usage.storageTotal,
      free: usage.storageFree,
      cache: _totalCache ?? 0,
    );
    return switch (_tab) {
      _ram => UsageCard(
        title: 'RAM',
        total: usage.ramTotal,
        format: (v) => '${(v / gib).toStringAsFixed(1)} GB',
        parts: [
          ('Usada', usage.ramUsed, PalaisTheme.teal),
          ('Disponible', usage.ramAvailable, PalaisTheme.silver),
        ],
      ),
      _cache => UsageCard(
        title: 'Almacenamiento',
        total: usage.storageTotal,
        format: (v) => '${(v / gb).toStringAsFixed(1)} GB',
        parts: [
          ('Usado', split.used, PalaisTheme.teal),
          if (_totalCache != null) ('Caché', split.cacheShown, _colors[_cache]),
          ('Disponible', usage.storageFree, PalaisTheme.silver),
        ],
      ),
      _ => UsageCard(
        title: 'Batería',
        header: 'Uso: últimas 6 horas',
        total: 100,
        format: (v) => '$v %',
        parts: [
          ('Usada', 100 - usage.battery, PalaisTheme.teal),
          ('Disponible', usage.battery, _colors[_battery]),
        ],
      ),
    };
  }

  /// Parte fija de arriba: gráfico y qué significa la lista.
  Widget _header() {
    final usage = _usage;
    return Column(
      children: [
        if (usage != null) _chart(usage),
        if (_busy || _reading) const LinearProgressIndicator(),
        if (_tab != _ram && !_reading && _values == null)
          const TextButton(
            onPressed: openUsageAccess,
            child: Text('Permitir acceso a datos de uso'),
          ),
      ],
    );
  }

  Widget _list() {
    final apps = _sortedApps();
    final values = _values;
    final listed = apps.fold(
      0,
      (sum, a) => sum + (values?[a.packageName] ?? 0),
    );
    // El 100 %: la caché total del equipo o el tiempo en pantalla sumado.
    final whole = _tab == _cache ? max(listed, _totalCache ?? 0) : listed;
    if (apps.isEmpty && !_reading) {
      return Center(
        child: Text(switch (_tab) {
          _ram => 'No hay apps abiertas.',
          _cache => 'Ninguna app tiene caché por borrar.',
          _ => 'No hay apps.',
        }),
      );
    }
    return ListView.builder(
      // Cada pestaña empieza arriba.
      key: ValueKey(_tab),
      itemCount: apps.length,
      itemBuilder: (context, i) {
        final app = apps[i];
        final share = whole > 0
            ? (values?[app.packageName] ?? 0) * 100 / whole
            : 0;
        final icon = app.icon == null
            ? const Icon(Icons.android, size: 40)
            : Image.memory(
                app.icon!,
                width: 40,
                height: 40,
                gaplessPlayback: true,
              );
        return LiquidGlassCard(
          blur: 0,
          borderRadius: 16,
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: _tab == _ram
              ? CheckboxListTile(
                  secondary: icon,
                  title: Text(app.name),
                  activeColor: _colors[_ram],
                  value: _selected.contains(app.packageName),
                  onChanged: _busy
                      ? null
                      : (checked) => setState(
                          () => checked!
                              ? _selected.add(app.packageName)
                              : _selected.remove(app.packageName),
                        ),
                )
              : ListTile(
                  leading: icon,
                  title: Text(app.name),
                  subtitle: _tab == _battery && _shouldRestrict(app)
                      ? const Text('Conviene restringir')
                      : null,
                  trailing: Text(
                    values == null
                        ? '—'
                        : share > 0 && share < 1
                        ? '<1 %'
                        : '${share.round()} %',
                  ),
                  onTap: () => _actions.openAppInfo(app.packageName),
                ),
        );
      },
    );
  }

  /// Botón del color de la gota de la pestaña actual.
  Widget _action(IconData icon, String label, VoidCallback onPressed) =>
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          style: FilledButton.styleFrom(
            backgroundColor: _colors[_tab],
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          icon: Icon(icon),
          label: Text(label),
          onPressed: _busy ? null : onPressed,
        ),
      );

  /// Parte fija de abajo, justo encima del menú.
  Widget _controls() => Padding(
    padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
    child: switch (_tab) {
      _ram => DeleteButton(
        key: const ValueKey(_ram),
        label: _selected.isEmpty
            ? 'Liberar RAM'
            : 'Liberar RAM (${_selected.length})',
        color: _colors[_ram],
        prepare: _busy ? null : _freeRam,
      ),
      _cache => DeleteButton(
        key: const ValueKey(_cache),
        label: 'Vaciar caché',
        color: _colors[_cache],
        prepare: _busy ? null : _clearCaches,
      ),
      _ => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SegmentedButton<PowerSavingLevel>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              foregroundColor: _colors[_battery],
              selectedBackgroundColor: _colors[_battery],
              selectedForegroundColor: Colors.white,
              side: BorderSide(color: _colors[_battery]),
            ),
            segments: const [
              ButtonSegment(
                value: PowerSavingLevel.off,
                label: Text('Apagado'),
              ),
              ButtonSegment(
                value: PowerSavingLevel.partial,
                label: Text('Parcial'),
              ),
              ButtonSegment(
                value: PowerSavingLevel.extreme,
                label: Text('Extremo'),
              ),
            ],
            selected: {_level},
            onSelectionChanged: (s) => setState(() => _level = s.first),
          ),
          const SizedBox(height: 6),
          _action(
            Icons.battery_saver,
            'Aplicar ahorro',
            () => _run(() async => (await _applySaving(), true)),
          ),
        ],
      ),
    },
  );

  @override
  Widget build(BuildContext context) {
    return LiquidBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text('Optimizador')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : LayoutBuilder(
                builder: (context, box) => Column(
                  children: [
                    // Con tope y desplazable: en horizontal o con letra grande
                    // no desborda la pantalla.
                    ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: box.maxHeight * 0.4,
                      ),
                      child: SingleChildScrollView(child: _header()),
                    ),
                    Expanded(child: _list()),
                    _controls(),
                  ],
                ),
              ),
        bottomNavigationBar: LiquidGlassBottomNav(
          items: const [
            (icon: Icons.memory, label: 'RAM'),
            (icon: Icons.cleaning_services, label: 'Caché'),
            (icon: Icons.battery_saver, label: 'Batería'),
          ],
          colores: _colors,
          currentIndex: _tab,
          onTap: (i) => setState(() => _tab = i),
        ),
      ),
    );
  }
}
