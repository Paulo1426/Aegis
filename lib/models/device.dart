/// SO estimado por el TTL de la respuesta ICMP. Heurística basada en los
/// valores de TTL por defecto más comunes; en una LAN de un solo salto el
/// TTL recibido es el TTL inicial del otro host, sin restarle hops.
///
/// shortcut: Linux, Android, macOS e iOS todos arrancan en TTL 64, así que
/// esta heurística NO los distingue entre sí — solo separa "tipo Windows"
/// (~128) de "tipo Unix" (~64) de "equipo de red" (~255, routers/switches).
/// Para distinguir Android de un Linux de escritorio haría falta
/// fingerprinting activo de pila TCP (orden de opciones, tamaño de
/// ventana), que dart:io no expone sin sockets crudos (requiere root).
enum OsGuess { windowsLike, unixLike, networkDevice, unknown }

OsGuess guessOsFromTtl(int? ttl) {
  if (ttl == null) return OsGuess.unknown;
  if (ttl > 128) return OsGuess.networkDevice;
  if (ttl > 64) return OsGuess.windowsLike;
  return OsGuess.unixLike;
}

extension OsGuessLabel on OsGuess {
  String get label => switch (this) {
    OsGuess.windowsLike => 'Tipo Windows (TTL~128)',
    OsGuess.unixLike => 'Tipo Unix/Android/iOS (TTL~64)',
    OsGuess.networkDevice => 'Equipo de red (TTL~255)',
    OsGuess.unknown => 'Desconocido',
  };
}

/// Dispositivo visto en el barrido de la subred local. MAC y fabricante quedan
/// fuera: Android 10+ bloquea la tabla ARP a apps de terceros sin root. Ver
/// ESPECIFICACION.md, Módulo 1.
class Device {
  final String ip;
  // Nombre publicado por el equipo o la red; null si no anuncia ninguno.
  final String? name;
  final bool reachable;
  final Duration? rtt;
  final int? ttl;
  final OsGuess osGuess;
  final DateTime lastSeen;

  const Device({
    required this.ip,
    this.name,
    required this.reachable,
    required this.osGuess,
    required this.lastSeen,
    this.rtt,
    this.ttl,
  });

  Device named(String? name) => Device(
    ip: ip,
    name: name,
    reachable: reachable,
    osGuess: osGuess,
    lastSeen: lastSeen,
    rtt: rtt,
    ttl: ttl,
  );
}
