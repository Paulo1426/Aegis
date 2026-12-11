import 'package:dart_ping/dart_ping.dart';
import 'package:flutter/services.dart';
import 'package:network_info_plus/network_info_plus.dart';

import '../models/device.dart';
import 'name_resolver.dart';

const _channel = MethodChannel('aegis/ram');

/// Ping sweep de la subred WiFi local. Ver ESPECIFICACION.md, Módulo 1.
class NetworkScanner {
  final NetworkInfo _info = NetworkInfo();

  /// Nombre de este teléfono (el que anuncia por Bluetooth/Wi-Fi Direct), o
  /// "Este teléfono" si el canal nativo falla.
  Future<String> _thisPhoneName() async {
    try {
      final name = await _channel.invokeMethod<String>('deviceName');
      return name ?? 'Este teléfono';
    } catch (_) {
      return 'Este teléfono';
    }
  }

  /// IP propia en la WiFi actual, o null si no hay WiFi / falta permiso de
  /// ubicación (Android exige ACCESS_FINE_LOCATION para esto desde API 29).
  Future<String?> ownIp() => _info.getWifiIP();

  /// IP del router (puerta de enlace), para administrarlo desde el
  /// navegador; null si no se puede leer (sin WiFi, sin permiso de
  /// ubicación, o el teléfono no la expone).
  Future<String?> gatewayIp() async {
    try {
      return await _info.getWifiGatewayIP();
    } catch (_) {
      return null;
    }
  }

  /// shortcut: barre solo el bloque /24 propio (254 IPs), sea cual sea la
  /// máscara. En redes grandes (universidad, empresa) no se ven los demás
  /// bloques; es a propósito, para no barrer miles de equipos ajenos.
  List<String> hostsForSubnet(String ownIp) {
    final parts = ownIp.split('.');
    if (parts.length != 4) return const [];
    final prefix = '${parts[0]}.${parts[1]}.${parts[2]}';
    return List.generate(254, (i) => '$prefix.${i + 1}');
  }

  /// Un solo ping a [ip]. No lanza si no hay respuesta: devuelve un Device
  /// con reachable=false.
  Future<Device> pingHost(String ip, {int timeoutSeconds = 1}) async {
    final ping = Ping(ip, count: 1, timeout: timeoutSeconds);
    PingResponse? response;
    try {
      await for (final data in ping.stream) {
        // Los timeouts también traen `response`: sin mirar `error` contarían
        // como equipo encendido.
        if (data.error == null && data.response != null) {
          response = data.response;
        }
      }
    } catch (_) {
      // Host sin respuesta, binario ping ausente, o permiso de red denegado:
      // en cualquier caso se reporta como no alcanzable, no como error fatal.
    }
    final now = DateTime.now();
    if (response == null) {
      return Device(
        ip: ip,
        reachable: false,
        osGuess: OsGuess.unknown,
        lastSeen: now,
      );
    }
    return Device(
      ip: ip,
      reachable: true,
      rtt: response.time,
      ttl: response.ttl,
      osGuess: guessOsFromTtl(response.ttl),
      lastSeen: now,
    );
  }

  /// Barre toda la subred en tandas de [concurrency] pings simultáneos
  /// (cada ping es un proceso del sistema; sin tope se dispararían 254 a
  /// la vez). Emite solo los hosts que respondieron, con su nombre si lo dan.
  Stream<Device> scan({int concurrency = 24, int timeoutSeconds = 1}) async* {
    final ip = await ownIp();
    if (ip == null) throw 'Sin IP de WiFi: conéctate a una red WiFi.';
    final gateway = await _info.getWifiGatewayIP();
    final thisName = await _thisPhoneName();
    final hosts = hostsForSubnet(ip);

    Future<Device> probe(String host) async {
      final device = await pingHost(host, timeoutSeconds: timeoutSeconds);
      if (!device.reachable) return device;
      if (host == ip) return device.named(thisName);
      final name = await resolveName(host);
      if (host != gateway) return device.named(name);
      return device.named(name == null ? 'Router' : 'Router · $name');
    }

    for (var i = 0; i < hosts.length; i += concurrency) {
      final batch = hosts.skip(i).take(concurrency);
      final results = await Future.wait(batch.map(probe));
      for (final device in results) {
        if (device.reachable) yield device;
      }
    }
  }
}
