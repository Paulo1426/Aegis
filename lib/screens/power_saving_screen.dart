import 'package:flutter/material.dart';
import 'package:installed_apps/installed_apps.dart';

import '../services/optimizer_actions.dart';
import '../services/shizuku_service.dart';
import '../widgets/shizuku_banner.dart';
import '../widgets/liquid_glass/liquid_background.dart';
import '../widgets/liquid_glass/liquid_glass_card.dart';

/// Ahorro de energía por niveles (Módulo 2). Ver tabla en ESPECIFICACION.md.
class PowerSavingScreen extends StatefulWidget {
  const PowerSavingScreen({super.key});

  @override
  State<PowerSavingScreen> createState() => _PowerSavingScreenState();
}

class _PowerSavingScreenState extends State<PowerSavingScreen> {
  final _actions = OptimizerActions(ShizukuService());

  ShizukuStatus _status = ShizukuStatus.notRunning;
  List<AppInfo> _apps = const [];
  PowerSavingLevel _level = PowerSavingLevel.partial;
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
    final apps = await InstalledApps.getInstalledApps(excludeSystemApps: false);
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

  Future<void> _activateShizuku() async {
    setState(() => _busy = true);
    final status = await _actions.shizuku.requestPermission();
    if (!mounted) return;
    setState(() {
      _status = status;
      _busy = false;
    });
  }

  Future<void> _apply() async {
    setState(() => _busy = true);
    try {
      final result = await _actions.applyPowerSaving(_apps, _level);
      _toast(result.message);
    } catch (e) {
      _toast('Falló: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final exempt = _level.exemptCategories;
    return LiquidBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text('Ahorro de energía')),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  ShizukuBanner(
                    status: _status,
                    busy: _busy,
                    onActivate: _activateShizuku,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: SegmentedButton<PowerSavingLevel>(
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
                      onSelectionChanged: (s) =>
                          setState(() => _level = s.first),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.battery_saver),
                        label: const Text('Aplicar'),
                        onPressed: _busy ? null : _apply,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  if (_busy) const LinearProgressIndicator(),
                  const Divider(height: 1),
                  Expanded(
                    child: ListView.builder(
                      itemCount: _apps.length,
                      itemBuilder: (context, i) {
                        final app = _apps[i];
                        final isExempt =
                            _level == PowerSavingLevel.off ||
                            exempt.contains(app.category);
                        return LiquidGlassCard(
                          blur: 0,
                          borderRadius: 16,
                          margin: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          child: ListTile(
                            title: Text(app.name),
                            subtitle: Text(app.category.name),
                            trailing: isExempt
                                ? const Chip(label: Text('Datos libres'))
                                : TextButton(
                                    onPressed: _busy
                                        ? null
                                        : () => _actions.openAppInfo(
                                            app.packageName,
                                          ),
                                    child: const Text('Restringida · Ajustes'),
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
