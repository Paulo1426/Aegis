import 'dart:math';

import 'package:flutter/services.dart';

const _channel = MethodChannel('aegis/ram');

/// Uso de RAM y almacenamiento del equipo, en bytes (ver MainActivity.kt).
class DeviceUsage {
  const DeviceUsage({
    required this.ramTotal,
    required this.ramAvailable,
    required this.storageTotal,
    required this.storageFree,
    this.battery = 0,
    this.canCloseApps = true,
    this.cache,
    this.cacheSupported = true,
  });

  final int ramTotal;
  final int ramAvailable;
  final int storageTotal;
  final int storageFree;
  // Carga actual, de 0 a 100.
  final int battery;
  // Desde Android 14 una app no puede cerrar los procesos de otras.
  final bool canCloseApps;
  // Caché de todas las apps; null sin "Acceso a datos de uso".
  final int? cache;
  // Android 8 o superior.
  final bool cacheSupported;

  int get ramUsed => max(0, ramTotal - ramAvailable);

  // Las tres porciones del almacenamiento suman el total sin solaparse.
  int get cacheShown => min(cache ?? 0, max(0, storageTotal - storageFree));
  int get storageUsed => max(0, storageTotal - storageFree - cacheShown);
}

Future<DeviceUsage> loadDeviceUsage() async {
  final data = (await _channel.invokeMapMethod<String, Object?>('usage'))!;
  return DeviceUsage(
    ramTotal: data['ramTotal']! as int,
    ramAvailable: data['ramAvailable']! as int,
    storageTotal: data['storageTotal']! as int,
    storageFree: data['storageFree']! as int,
    battery: data['battery']! as int,
    canCloseApps: data['canCloseApps']! as bool,
    cache: data['cache'] as int?,
    cacheSupported: data['cacheSupported']! as bool,
  );
}

/// Total, libre y (con "Acceso a datos de uso") detalle por tipo, en bytes.
Future<({int total, int free, Map<String, int>? breakdown})>
loadStorage() async {
  final data = (await _channel.invokeMapMethod<String, Object?>('storage'))!;
  return (
    total: data['storageTotal']! as int,
    free: data['storageFree']! as int,
    breakdown: (data['breakdown'] as Map?)?.cast<String, int>(),
  );
}

/// En GB desde 1 GB; por debajo, en MB. Decimales, como los anuncia Android.
String formatSize(int bytes) => bytes >= 1000000000
    ? '${(bytes / 1e9).toStringAsFixed(1)} GB'
    : '${(bytes / 1e6).toStringAsFixed(1)} MB';

/// Bytes de caché de cada paquete; null sin "Acceso a datos de uso".
Future<Map<String, int>?> loadAppCaches(List<String> packages) =>
    _channel.invokeMapMethod<String, int>('appCaches', {'packages': packages});

/// De [packages], las que siguen abiertas y se pueden cerrar.
Future<Set<String>> loadRunningApps(List<String> packages) async => {
  ...?await _channel.invokeListMethod<String>('runningApps', {
    'packages': packages,
  }),
};

/// Tamaño (app + datos) por paquete; `null` sin "Acceso a datos de uso".
Future<Map<String, int>?> loadAppSizes(List<String> packages) =>
    _channel.invokeMapMethod<String, int>('appSizes', {'packages': packages});

/// Permisos que se conceden en Ajustes. [files] es `null` si no existe.
typedef SpecialAccess = ({bool usage, bool? files, bool accessibility});

Future<SpecialAccess> loadSpecialAccess() async {
  final access = await _channel.invokeMapMethod<String, bool?>('specialAccess');
  return (
    usage: access?['usage'] ?? false,
    files: access?['files'],
    accessibility: access?['accessibility'] ?? false,
  );
}

Future<bool> isFirstRun() async =>
    await _channel.invokeMethod<bool>('isFirstRun') ?? false;

Future<void> finishSetup() => _channel.invokeMethod('finishSetup');

Future<void> openUsageAccess() => _channel.invokeMethod('openUsageAccess');
