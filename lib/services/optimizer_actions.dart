import 'package:flutter/services.dart';
import 'package:installed_apps/installed_apps.dart';

/// Canal nativo, ver MainActivity.kt.
const _channel = MethodChannel('aegis/ram');

/// Nivel de ahorro de energía: decide qué apps conviene restringir. Android no
/// deja a una app normal activar el ahorro de batería ni restringir a otras:
/// la app marca cuáles y abre la pantalla del sistema.
enum PowerSavingLevel { off, partial, extreme }

extension PowerSavingLevelCategories on PowerSavingLevel {
  /// Categorías (`ApplicationInfo.category`) que quedan SIN restricción en
  /// este nivel. Ver tabla en ESPECIFICACION.md.
  ///
  /// Límite real: `category` solo viene poblada si la propia app la
  /// declaró en su manifest (`android:appCategory`, Android 8+); muchas
  /// apps —sobre todo de terceros o viejas— quedan como `undefined` y caen
  /// del lado restringido aunque el usuario las use seguido.
  Set<AppCategory> get exemptCategories => switch (this) {
    PowerSavingLevel.off => AppCategory.values.toSet(),
    PowerSavingLevel.partial => const {
      AppCategory.social,
      AppCategory.productivity,
      AppCategory.audio,
      AppCategory.video,
      AppCategory.image,
    },
    PowerSavingLevel.extreme => const {AppCategory.social},
  };
}

/// Optimización con permisos normales: sin root ni apps auxiliares.
class OptimizerActions {
  const OptimizerActions();

  /// `ActivityManager.killBackgroundProcesses`. Desde Android 14 solo afecta a
  /// la propia app: revisar `DeviceUsage.canCloseApps` antes de prometer nada.
  Future<void> closeBackgroundApps(List<String> packages) async {
    for (final package in packages) {
      await _channel.invokeMethod('killBackgroundProcesses', {
        'package': package,
      });
    }
  }

  /// El usuario activó el servicio de accesibilidad (CacheCleanerService.kt).
  Future<bool> autoCleanReady() async =>
      await _channel.invokeMethod<bool>('autoCleanReady') ?? false;

  Future<void> openAccessibilitySettings() =>
      _channel.invokeMethod('openAccessibilitySettings');

  /// El servicio de accesibilidad recorre Ajustes y pulsa "Borrar caché" app
  /// por app. Vuelve apenas arranca el recorrido, con cuántas va a visitar.
  Future<int> autoClearCaches(List<String> packages) async =>
      await _channel.invokeMethod<int>('autoClean', {'packages': packages}) ??
      0;

  /// El mismo servicio pulsa "Forzar detención" en cada app. Devuelve cuántas
  /// va a visitar.
  Future<int> forceStop(List<String> packages) async =>
      await _channel.invokeMethod<int>('forceStop', {'packages': packages}) ??
      0;

  /// Pantalla de "Ahorro de batería" de Android.
  Future<void> openBatterySaver() => _channel.invokeMethod('openBatterySaver');

  /// Ficha de la app en Ajustes: forzar detención, borrar caché, restringir
  /// batería.
  void openAppInfo(String packageName) {
    InstalledApps.openSettings(packageName);
  }
}
