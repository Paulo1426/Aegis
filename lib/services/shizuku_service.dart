import 'package:shizuku_api_plugin/shizuku_api.dart';

/// Estado de disponibilidad de Shizuku, en el orden en que hay que revisarlo:
/// primero si el servicio corre, luego si esta app tiene permiso.
enum ShizukuStatus {
  /// El servicio Shizuku no está corriendo (depuración inalámbrica/root no
  /// activados, o la app Shizuku no inició el servicio). No se puede ni
  /// mostrar el diálogo de permiso en este estado.
  notRunning,

  /// Shizuku corre pero esta app aún no tiene permiso concedido.
  denied,

  /// Shizuku corre y esta app puede ejecutar comandos con privilegio shell.
  granted,
}

/// Envuelve shizuku_api_plugin: ping -> checkPermission -> requestPermission
/// -> runCommand, en ese orden, como exige el plugin.
class ShizukuService {
  final ShizukuApi _api = ShizukuApi();

  /// Revisa el estado actual sin pedir el diálogo de permiso.
  Future<ShizukuStatus> checkStatus() async {
    final running = await _api.pingBinder() ?? false;
    if (!running) return ShizukuStatus.notRunning;
    final granted = await _api.checkPermission() ?? false;
    return granted ? ShizukuStatus.granted : ShizukuStatus.denied;
  }

  /// Pide el permiso (muestra el diálogo de Shizuku). Solo tiene efecto si
  /// el servicio ya está corriendo; si no, devuelve notRunning sin diálogo.
  Future<ShizukuStatus> requestPermission() async {
    final running = await _api.pingBinder() ?? false;
    if (!running) return ShizukuStatus.notRunning;
    final granted = await _api.requestPermission() ?? false;
    return granted ? ShizukuStatus.granted : ShizukuStatus.denied;
  }

  /// Ejecuta [command] con privilegio shell de Shizuku. Llamar solo cuando
  /// [checkStatus] ya dio `granted` — si no, lanza [StateError].
  Future<String?> run(String command) async {
    final granted = await _api.checkPermission() ?? false;
    if (!granted) {
      throw StateError(
        'Shizuku sin permiso: llama checkStatus()/requestPermission() antes de run().',
      );
    }
    return _api.runCommand(command);
  }
}
