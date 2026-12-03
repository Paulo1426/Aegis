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
      for (final pkg in packages) {
        await shizuku.run('am kill $pkg');
      }
      return OptimizerResult(OptimizerOutcome.done,
          '${packages.length} app(s) liberadas de RAM (Shizuku).');
    }
    for (final pkg in packages) {
      await _ramChannel
          .invokeMethod('killBackgroundProcesses', {'package': pkg});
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
      return const OptimizerResult(OptimizerOutcome.needsShizuku,
          'Borrar caché de todas las apps a la vez necesita Shizuku. Sin él, hazlo app por app.');
    }
    // Número grande = "libera cuanta caché puedas", vacía LRU de todas las apps.
    await shizuku.run('pm trim-caches 999999999999');
    return const OptimizerResult(
        OptimizerOutcome.done, 'Caché de todas las apps vaciada.');
  }

  /// Ruta manual para una sola app: abre su pantalla de info en Ajustes
  /// (ahí viven tanto "Borrar caché" como "Restringir datos en segundo
  /// plano"). Para usar cuando no hay Shizuku.
  void openAppInfo(String packageName) {
    InstalledApps.openSettings(packageName);
  }

  /// Desinstala [packageName]. Con Shizuku: `pm uninstall -k --user 0`,
  /// automático, igual al script adb que ya probaste. Sin Shizuku: diálogo
  /// de desinstalar del sistema (`installed_apps`); si es app de sistema,
  /// Android puede ofrecer solo "Desactivar" ahí mismo — es el máximo
  /// posible sin Shizuku, no un error de la app.
  /// UID de un paquete, leído con `pm list packages -U` (formato
  /// documentado `package:<pkg> uid:<uid>`). Lo necesita `cmd netpolicy`
  /// porque trabaja por UID, no por nombre de paquete.
  Future<int?> _uidFor(String packageName) async {
    final output = await shizuku.run('pm list packages -U $packageName');
    if (output == null) return null;
    for (final line in output.split('\n')) {
      final match =
          RegExp(r'^package:(\S+)\s+uid:(\d+)').firstMatch(line.trim());
      if (match != null && match.group(1) == packageName) {
        return int.tryParse(match.group(2)!);
      }
    }
    return null;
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
      return const OptimizerResult(OptimizerOutcome.needsShizuku,
          'El ahorro de energía por niveles necesita Shizuku autorizado.');
    }
    if (level == PowerSavingLevel.off) {
      await shizuku.run('cmd netpolicy set restrict-background false');
      return const OptimizerResult(
          OptimizerOutcome.done, 'Ahorro de energía desactivado.');
    }

    await shizuku.run('cmd netpolicy set restrict-background true');
    final exempt = level.exemptCategories;
    var exemptCount = 0;
    var restrictedCount = 0;
    for (final app in apps) {
      final uid = await _uidFor(app.packageName);
      if (uid == null) continue;
      if (exempt.contains(app.category)) {
        await shizuku.run('cmd netpolicy add restrict-background-whitelist $uid');
        exemptCount++;
      } else {
        await shizuku
            .run('cmd netpolicy remove restrict-background-whitelist $uid');
        restrictedCount++;
      }
    }
    return OptimizerResult(
      OptimizerOutcome.done,
      '$exemptCount app(s) con datos libres, $restrictedCount restringidas en 2do plano.',
    );
  }

  Future<OptimizerResult> uninstallApp(String packageName) async {
    if (await shizuku.checkStatus() == ShizukuStatus.granted) {
      final output = await shizuku.run('pm uninstall -k --user 0 $packageName');
      final ok = (output ?? '').toLowerCase().contains('success');
      return OptimizerResult(
        ok ? OptimizerOutcome.done : OptimizerOutcome.error,
        ok ? 'Desinstalada.' : 'Falló: ${output ?? "sin respuesta del shell"}',
      );
    }
    final confirmed = await InstalledApps.uninstallApp(packageName) ?? false;
    return OptimizerResult(
      confirmed ? OptimizerOutcome.done : OptimizerOutcome.needsUserTap,
      confirmed
          ? 'Desinstalada.'
          : 'Confirma en el diálogo del sistema (puede ofrecer solo "Desactivar" sin Shizuku).',
    );
  }
}
