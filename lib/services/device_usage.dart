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
    this.cache,
    this.cacheSupported = true,
  });

  final int ramTotal;
  final int ramAvailable;
  final int storageTotal;
  final int storageFree;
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
    cache: data['cache'] as int?,
    cacheSupported: data['cacheSupported']! as bool,
  );
}

Future<void> openUsageAccess() => _channel.invokeMethod('openUsageAccess');
