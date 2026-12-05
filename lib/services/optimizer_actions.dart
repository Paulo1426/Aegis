import 'package:flutter/services.dart';
import 'package:installed_apps/installed_apps.dart';

import 'shizuku_service.dart';

/// `ActivityManager.killBackgroundProcesses`: API pública, permiso normal
/// (`KILL_BACKGROUND_PROCESSES`, se otorga solo al instalar). Sin plugin de
/// Flutter que la exponga, de ahí el canal nativo en `MainActivity.kt`.
/// Es lo mismo que usan los "RAM booster" de Play Store sin root/Shizuku;
/// límite real: solo mata procesos en caché que Android ya iba a matar
/// solo (LMK), el beneficio es mayormente cosmético, no mágico.
const _ramChannel = MethodChannel('aegis/ram');

/// Nivel de ahorro de energía. Se implementa restringiendo datos de fondo
/// por app (Data Saver de Android, `cmd netpolicy`) — reduce batería al
/// cortar la red en 2do plano, aunque el nombre de Android para esto es
/// "ahorro de datos", no "de energía". Solo con Shizuku: sin privilegio no
/// hay forma de aplicarlo a todas las apps de un golpe, usar [OptimizerActions.openAppInfo]
/// app por app como ruta manual.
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

/// Qué pasó al pedir una acción de optimización.
enum OptimizerOutcome {
  /// Shizuku la ejecutó sola, sin más toques del usuario.
  done,

  /// Se abrió la pantalla del sistema; el usuario debe tocar el botón ahí.
  needsUserTap,

  /// La acción solo es posible con Shizuku autorizado (no hay ruta manual).
  needsShizuku,

  /// Shizuku estaba autorizado pero el comando falló.
  error,
}

class OptimizerResult {
  final OptimizerOutcome outcome;
  final String message;
  const OptimizerResult(this.outcome, this.message);
}

/// UID por paquete, leído de `pm list packages -U` (`package:<pkg> uid:<uid>`).
/// Lo necesita `cmd netpolicy`, que trabaja por UID y no por nombre.
Map<String, int> parseUids(String output) => {
  for (final m in RegExp(
    r'^package:(\S+)\s+uid:(\d+)',
    multiLine: true,
  ).allMatches(output))
    m.group(1)!: int.parse(m.group(2)!),
};

/// Paquetes de la salida de `pm list packages` (`package:<pkg>`).
Set<String> parsePackages(String output) => {
  for (final m in RegExp(r'^package:(\S+)', multiLine: true).allMatches(output))
    m.group(1)!,
};

/// Apps que no se dejan desactivar: sin ellas se pierde el control del equipo
/// o la forma de reactivar. [keyboard] y [launcher] son los componentes en uso
/// (`<pkg>/<clase>`).
/// shortcut: lista fija más teclado y launcher actuales; no cubre apps
/// esenciales propias de cada fabricante. Ampliar si aparece alguna.
bool isEssentialApp(
  String packageName, {
  String keyboard = '',
  String launcher = '',
}) =>
    const {
      'com.example.escaneo_red',
      'moe.shizuku.privileged.api',
      'android',
      'com.android.systemui',
      'com.android.settings',
      'com.android.phone',
      'com.google.android.gms',
    }.contains(packageName) ||
    packageName == keyboard.trim().split('/').first ||
    packageName == launcher.trim().split('\n').last.split('/').first;

/// Decide, por acción, si usar el shell privilegiado de Shizuku (automático)
/// o la ruta manual de `installed_apps` (el usuario confirma). Ver tabla en
/// ESPECIFICACION.md, Módulo 2.
class OptimizerActions {
  final ShizukuService shizuku;
  const OptimizerActions(this.shizuku);

  Future<ShizukuStatus> shizukuStatus() => shizuku.checkStatus();

  /// Mata procesos en 2do plano de [packages]. Con Shizuku usa `am kill`
  /// (más agresivo, mata aunque no esté en caché). Sin Shizuku usa
  /// `ActivityManager.killBackgroundProcesses` (API pública, mismo truco que
  /// los "RAM booster" de Play Store) — solo limpia procesos ya en caché que
  /// Android iba a matar solo, por eso el beneficio real es menor.
  Future<OptimizerResult> freeRam(List<String> packages) async {
    if (await shizuku.checkStatus() == ShizukuStatus.granted) {
      var freed = 0;
      for (final pkg in packages) {
        try {
          await shizuku.run('am kill $pkg');
          freed++;
        } catch (_) {
          // Una app que no se deja matar no debe frenar al resto.
        }
      }
      return OptimizerResult(
        freed > 0 ? OptimizerOutcome.done : OptimizerOutcome.error,
        '$freed de ${packages.length} app(s) liberadas de RAM (Shizuku).',
      );
    }
    for (final pkg in packages) {
      await _ramChannel.invokeMethod('killBackgroundProcesses', {
        'package': pkg,
      });
    }
    return OptimizerResult(
      OptimizerOutcome.done,
      '${packages.length} app(s) liberadas de RAM.',
    );
  }

  /// Borra caché de TODAS las apps de un golpe (equivalente al modo
  /// root/Shizuku de 1Tap Cleaner). Sin Shizuku, no hay forma de hacerlo de
  /// una sola vez: usar [openCacheSettingsFor] app por app.
  Future<OptimizerResult> clearAllCaches() async {
    if (await shizuku.checkStatus() != ShizukuStatus.granted) {
      return const OptimizerResult(
        OptimizerOutcome.needsShizuku,
        'Borrar caché de todas las apps a la vez necesita Shizuku. Sin él, hazlo app por app.',
      );
    }
    // Número grande = "libera cuanta caché puedas", vacía LRU de todas las apps.
    await shizuku.run('pm trim-caches 999999999999');
    return const OptimizerResult(
      OptimizerOutcome.done,
      'Caché de todas las apps vaciada.',
    );
  }

  /// El usuario activó el servicio de accesibilidad (CacheCleanerService.kt).
  Future<bool> autoCleanReady() async =>
      await _ramChannel.invokeMethod<bool>('autoCleanReady') ?? false;

  Future<void> openAccessibilitySettings() =>
      _ramChannel.invokeMethod('openAccessibilitySettings');

  /// Sin Shizuku: el servicio de accesibilidad recorre Ajustes y pulsa
  /// "Borrar caché" app por app. Vuelve apenas arranca el recorrido.
  Future<OptimizerResult> autoClearCaches(List<String> packages) async {
    final count =
        await _ramChannel.invokeMethod<int>('autoClean', {
          'packages': packages,
        }) ??
        0;
    return OptimizerResult(
      OptimizerOutcome.done,
      count == 0
          ? 'Ninguna app tiene caché que valga la pena borrar.'
          : 'Borrando la caché de $count app(s)…',
    );
  }

  /// Ruta manual para una sola app: abre su pantalla de info en Ajustes
  /// (ahí viven tanto "Borrar caché" como "Restringir datos en segundo
  /// plano"). Para usar cuando no hay Shizuku.
  void openAppInfo(String packageName) {
    InstalledApps.openSettings(packageName);
  }

  /// Aplica el ahorro de energía: activa Data Saver (`cmd netpolicy set
  /// restrict-background true`) y, por cada app de [apps], la deja libre
  /// de restricción si su categoría entra en [level].exemptCategories, o
  /// restringida si no. `off` apaga Data Saver entero.
  Future<OptimizerResult> applyPowerSaving(
    List<AppInfo> apps,
    PowerSavingLevel level,
  ) async {
    if (await shizuku.checkStatus() != ShizukuStatus.granted) {
      return const OptimizerResult(
        OptimizerOutcome.needsShizuku,
        'El ahorro de energía por niveles necesita Shizuku autorizado.',
      );
    }
    if (level == PowerSavingLevel.off) {
      await shizuku.run('cmd netpolicy set restrict-background false');
      return const OptimizerResult(
        OptimizerOutcome.done,
        'Ahorro de energía desactivado.',
      );
    }

    await shizuku.run('cmd netpolicy set restrict-background true');
    final exempt = level.exemptCategories;
    final uids = parseUids(await shizuku.run('pm list packages -U'));
    var exemptCount = 0;
    var restrictedCount = 0;
    var failedCount = 0;
    for (final app in apps) {
      final uid = uids[app.packageName];
      final free = exempt.contains(app.category);
      try {
        if (uid == null) throw StateError('sin UID');
        await shizuku.run(
          'cmd netpolicy ${free ? 'add' : 'remove'} restrict-background-whitelist $uid',
        );
        free ? exemptCount++ : restrictedCount++;
      } catch (_) {
        failedCount++;
      }
    }
    return OptimizerResult(
      failedCount < apps.length || apps.isEmpty
          ? OptimizerOutcome.done
          : OptimizerOutcome.error,
      '$exemptCount app(s) con datos libres, $restrictedCount restringidas en 2do plano'
      '${failedCount > 0 ? ', $failedCount sin cambiar' : ''}.',
    );
  }

  /// Paquetes desactivados en este momento. Requiere Shizuku autorizado.
  Future<Set<String>> disabledPackages() async =>
      parsePackages(await shizuku.run('pm list packages -d --user 0'));

  /// Desactiva o reactiva [packageName] (`pm disable-user` / `pm enable`).
  /// Reversible: no borra la app ni sus datos. Solo con Shizuku: Android no
  /// tiene un permiso normal que deje a una app cambiar el estado de otra.
  Future<OptimizerResult> setAppEnabled(
    String packageName, {
    required bool enabled,
  }) async {
    if (await shizuku.checkStatus() != ShizukuStatus.granted) {
      return const OptimizerResult(
        OptimizerOutcome.needsShizuku,
        'Desactivar apps necesita Shizuku autorizado.',
      );
    }
    if (!enabled &&
        isEssentialApp(
          packageName,
          keyboard: await shizuku.run(
            'settings get secure default_input_method',
          ),
          launcher: await shizuku.run(
            'cmd package resolve-activity --brief '
            '-a android.intent.action.MAIN -c android.intent.category.HOME',
          ),
        )) {
      return const OptimizerResult(
        OptimizerOutcome.error,
        'Es una app esencial del equipo: no se desactiva.',
      );
    }
    await shizuku.run(
      'pm ${enabled ? 'enable' : 'disable-user'} --user 0 $packageName',
    );
    return OptimizerResult(
      OptimizerOutcome.done,
      enabled ? 'App activada.' : 'App desactivada.',
    );
  }
}
