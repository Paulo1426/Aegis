import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Nombre que el propio equipo (o el DNS de la red) publica para [ip], o null.
/// Pregunta a la vez por mDNS (Apple, Linux, impresoras, TVs), NetBIOS
/// (Windows, NAS) y DNS inverso (nombres que el router conoce). Todo va dirigido
/// a esa sola IP o al DNS de la red.
Future<String?> resolveName(String ip) async {
  final names = await Future.wait([
    _askUdp(ip, 5353, ptrQuery(ip), parsePtrResponse),
    _askUdp(ip, 137, netbiosQuery, parseNetbiosResponse),
    _reverseDns(ip),
  ]);
  return names.nonNulls.firstOrNull;
}

Future<String?> _reverseDns(String ip) async {
  try {
    final result = await InternetAddress(
      ip,
    ).reverse().timeout(const Duration(seconds: 2));
    return result.host == ip ? null : cleanName(result.host);
  } catch (_) {
    return null;
  }
}

Future<String?> _askUdp(
  String ip,
  int port,
  List<int> query,
  String? Function(Uint8List) parse,
) async {
  RawDatagramSocket? socket;
  try {
    socket = await RawDatagramSocket.bind(InternetAddress.anyIPv4, 0);
    socket.send(query, InternetAddress(ip), port);
    await for (final event in socket.timeout(const Duration(seconds: 1))) {
      if (event != RawSocketEvent.read) continue;
      final packet = socket.receive();
      if (packet != null && packet.address.address == ip) {
        return parse(packet.data);
      }
    }
  } catch (_) {
    // Sin respuesta o puerto cerrado: ese método no da nombre.
  } finally {
    socket?.close();
  }
  return null;
}

/// Consulta DNS "PTR de d.c.b.a.in-addr.arpa". Enviada directo al equipo por
/// el puerto mDNS, responde por unicast (RFC 6762 §6.7).
List<int> ptrQuery(String ip) => [
  0x12, 0x34, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, //
  for (final label in [...ip.split('.').reversed, 'in-addr', 'arpa']) ...[
    label.length,
    ...ascii.encode(label),
  ],
  0, 0, 12, 0, 1,
];

/// Consulta NetBIOS "node status" para el nombre comodín `*`.
final List<int> netbiosQuery = [
  0x12, 0x34, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, //
  32, ...ascii.encode('CK${'A' * 30}'), 0, 0, 0x21, 0, 1,
];

// Los paquetes vienen de equipos ajenos: cualquier índice fuera de rango
// descarta la respuesta.
String? parsePtrResponse(Uint8List data) {
  try {
    final view = ByteData.sublistView(data);
    var pos = 12;
    for (var i = 0; i < view.getUint16(4); i++) {
      pos = _readName(data, pos).$2 + 4;
    }
    for (var i = 0; i < view.getUint16(6); i++) {
      pos = _readName(data, pos).$2;
      final type = view.getUint16(pos);
      final length = view.getUint16(pos + 8);
      pos += 10;
      if (type == 12) return cleanName(_readName(data, pos).$1);
      pos += length;
    }
  } on RangeError {
    return null;
  }
  return null;
}

String? parseNetbiosResponse(Uint8List data) {
  try {
    final view = ByteData.sublistView(data);
    // Cabecera, nombre, tipo, clase, TTL y largo; luego la tabla de nombres.
    var pos = _readName(data, 12).$2 + 10;
    final count = view.getUint8(pos++);
    for (var i = 0; i < count; i++, pos += 18) {
      final isGroup = view.getUint16(pos + 16) & 0x8000 != 0;
      // Sufijo 0x00 sin bit de grupo = nombre del equipo.
      if (view.getUint8(pos + 15) == 0 && !isGroup) {
        return cleanName(latin1.decode(data.sublist(pos, pos + 15)));
      }
    }
  } on RangeError {
    return null;
  }
  return null;
}

/// Nombre DNS en [pos] y la posición que le sigue. Limita los punteros de
/// compresión para que un paquete malicioso no genere un bucle.
(String, int) _readName(Uint8List data, int pos) {
  final labels = <String>[];
  int? end;
  var jumps = 0;
  while (data[pos] != 0) {
    final length = data[pos];
    if (length >= 0xC0) {
      if (++jumps > 10) throw RangeError('demasiados punteros');
      end ??= pos + 2;
      pos = (length & 0x3F) << 8 | data[pos + 1];
    } else {
      labels.add(
        utf8.decode(
          data.sublist(pos + 1, pos + 1 + length),
          allowMalformed: true,
        ),
      );
      pos += 1 + length;
    }
  }
  return (labels.join('.'), end ?? pos + 1);
}

/// Quita caracteres de control, el sufijo `.local` y recorta nombres enormes.
String? cleanName(String raw) {
  var name = raw
      .replaceAll(RegExp(r'[\x00-\x1F\x7F-\x9F\u202A-\u202E\u2066-\u2069]'), '')
      .trim()
      .replaceFirst(RegExp(r'\.local\.?$'), '');
  if (name.length > 64) name = name.substring(0, 64);
  return name.isEmpty ? null : name;
}
