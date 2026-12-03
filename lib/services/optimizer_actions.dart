import 'package:installed_apps/installed_apps.dart';

import 'shizuku_service.dart';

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

  /// Mata procesos en 2do plano de [packages]. Sin Shizuku no hay ruta
  /// manual equivalente (Android no expone esto a terceros ni por Ajustes).
  Future<OptimizerResult> freeRam(List<String> packages) async {
    if (await shizuku.checkStatus() != ShizukuStatus.granted) {
      return const OptimizerResult(OptimizerOutcome.needsShizuku,
          'Liberar RAM de otras apps necesita Shizuku autorizado.');
    }
    for (final pkg in packages) {
      await shizuku.run('am kill $pkg');
    }
    return OptimizerResult(
        OptimizerOutcome.done, '${packages.length} app(s) liberadas de RAM.');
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

  /// Ruta manual para una sola app: abre su pantalla de Almacenamiento; el
  /// usuario toca "Borrar caché" ahí. Para usar cuando no hay Shizuku.
  void openCacheSettingsFor(String packageName) {
    InstalledApps.openSettings(packageName);
  }

  /// Desinstala [packageName]. Con Shizuku: `pm uninstall -k --user 0`,
  /// automático, igual al script adb que ya probaste. Sin Shizuku: diálogo
  /// de desinstalar del sistema (`installed_apps`); si es app de sistema,
  /// Android puede ofrecer solo "Desactivar" ahí mismo — es el máximo
  /// posible sin Shizuku, no un error de la app.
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
