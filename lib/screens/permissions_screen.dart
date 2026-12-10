import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:photo_manager/photo_manager.dart';

import '../services/device_usage.dart';
import '../services/file_cleaner_service.dart';
import '../services/optimizer_actions.dart';
import '../widgets/liquid_glass/liquid_background.dart';
import '../widgets/liquid_glass/liquid_glass_card.dart';
import 'home_menu_screen.dart';

/// Se muestra la primera vez que se abre la app. Todo es opcional: cada módulo
/// vuelve a pedir lo suyo cuando se usa.
class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> {
  late final AppLifecycleListener _lifecycle;
  bool _location = false;
  bool _photos = false;
  SpecialAccess? _special;

  @override
  void initState() {
    super.initState();
    // Los permisos especiales se conceden en Ajustes: se releen al volver.
    _lifecycle = AppLifecycleListener(onResume: _refresh);
    _askRuntime();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  /// Los que tienen diálogo de Android salen solos, uno tras otro.
  Future<void> _askRuntime() async {
    await _attempt(() => Permission.locationWhenInUse.request());
    await _attempt(PhotoManager.requestPermissionExtend);
    await _refresh();
  }

  /// Un permiso que falla no debe impedir pedir o leer los demás.
  Future<T?> _attempt<T>(Future<T> Function() action) async {
    try {
      return await action();
    } catch (_) {
      return null;
    }
  }

  Future<void> _refresh() async {
    // Tres lecturas independientes: se piden todas antes de esperar
    // cualquiera, para que corran a la vez en vez de una tras otra.
    final location = _attempt(() => Permission.locationWhenInUse.status);
    final photos = _attempt(
      () => PhotoManager.getPermissionState(
        requestOption: const PermissionRequestOption(),
      ),
    );
    final special = _attempt(loadSpecialAccess);
    final (loc, photo, acc) = (await location, await photos, await special);
    if (!mounted) return;
    setState(() {
      _location = loc?.isGranted ?? false;
      _photos = photo?.hasAccess ?? false;
      _special = acc;
    });
  }

  Future<void> _askLocation() async {
    final status = await _attempt(() => Permission.locationWhenInUse.request());
    // Tras dos negativas Android ya no muestra el diálogo.
    if (status?.isPermanentlyDenied ?? false) await openAppSettings();
    await _refresh();
  }

  Future<void> _askPhotos() async {
    final state = await _attempt(PhotoManager.requestPermissionExtend);
    if (!(state?.hasAccess ?? false)) await _attempt(PhotoManager.openSetting);
    await _refresh();
  }

  Future<void> _continue() async {
    await _attempt(finishSetup);
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(builder: (_) => const HomeMenuScreen()),
    );
  }

  Widget _row(
    IconData icon,
    String title,
    String why,
    bool granted,
    VoidCallback ask,
  ) {
    return LiquidGlassCard(
      blur: 0,
      borderRadius: 16,
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: ListTile(
        leading: Icon(icon),
        title: Text(title),
        subtitle: Text(why),
        trailing: granted
            ? const Icon(
                Icons.check_circle,
                color: Color(0xFF2E7D46),
                semanticLabel: 'Concedido',
              )
            : TextButton(onPressed: ask, child: const Text('Permitir')),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final special = _special;
    return LiquidBackground(
      child: Scaffold(
        appBar: AppBar(title: const Text('Permisos')),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(12),
                  children: [
                    const Text(
                      'Aegis necesita estos permisos para funcionar. Puedes '
                      'saltarte alguno: se pedirá cuando uses esa función.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    _row(
                      Icons.location_on,
                      'Ubicación',
                      'Para escanear tu red WiFi.',
                      _location,
                      _askLocation,
                    ),
                    _row(
                      Icons.photo_library,
                      'Fotos y videos',
                      'Para buscar archivos grandes o duplicados.',
                      _photos,
                      _askPhotos,
                    ),
                    _row(
                      Icons.bar_chart,
                      'Acceso a datos de uso',
                      'Tamaños, caché y tiempo de uso de las apps.',
                      special?.usage ?? false,
                      openUsageAccess,
                    ),
                    if (special?.files != null)
                      _row(
                        Icons.folder,
                        'Acceso a todos los archivos',
                        'Para ver y borrar audio y documentos.',
                        special!.files!,
                        openFilesAccess,
                      ),
                    _row(
                      Icons.accessibility_new,
                      'Accesibilidad',
                      'Para cerrar apps y borrar caché. Permite ver la '
                          'pantalla y pulsar botones; Aegis solo lo usa en '
                          'Ajustes cuando tú lo pides.\nSi está bloqueado: '
                          'Ajustes > Aplicaciones > Aegis > ⋮ > Permitir '
                          'ajustes restringidos.',
                      special?.accessibility ?? false,
                      const OptimizerActions().openAccessibilitySettings,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _continue,
                    child: const Text('Continuar'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
