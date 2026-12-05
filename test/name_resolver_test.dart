import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:escaneo_red/services/name_resolver.dart';

List<int> label(String text) => [text.length, ...ascii.encode(text)];

void main() {
  test('lee el nombre de una respuesta mDNS con puntero de compresión', () {
    final query = ptrQuery('192.168.1.7');
    final target = [...label('MacBook'), ...label('local'), 0];
    final packet = Uint8List.fromList([
      0x12, 0x34, 0x84, 0, 0, 1, 0, 1, 0, 0, 0, 0, //
      ...query.skip(12),
      0xC0, 12, 0, 12, 0, 1, 0, 0, 0, 120, 0, target.length,
      ...target,
    ]);
    expect(parsePtrResponse(packet), 'MacBook');
  });

  test('lee el nombre del equipo e ignora el grupo en NetBIOS', () {
    List<int> entry(String name, int flags) => [
      ...ascii.encode(name.padRight(15)),
      0,
      flags,
      0,
    ];
    final packet = Uint8List.fromList([
      0x12, 0x34, 0x84, 0, 0, 0, 0, 1, 0, 0, 0, 0, //
      ...netbiosQuery.sublist(12, 46),
      0, 0x21, 0, 1, 0, 0, 0, 0, 0, 37,
      2,
      ...entry('WORKGROUP', 0x84),
      ...entry('PC-SALA', 0x04),
    ]);
    expect(parseNetbiosResponse(packet), 'PC-SALA');
  });

  test('paquetes truncados o con bucle de punteros no rompen nada', () {
    final loop = Uint8List.fromList([
      0,
      0,
      0,
      0,
      0,
      1,
      0,
      1,
      0,
      0,
      0,
      0,
      0xC0,
      12,
    ]);
    expect(parsePtrResponse(loop), isNull);
    expect(parseNetbiosResponse(loop), isNull);
    expect(parsePtrResponse(Uint8List(3)), isNull);
    expect(parseNetbiosResponse(Uint8List(13)), isNull);
  });

  test('limpia caracteres de control de nombres ajenos', () {
    expect(cleanName('tv\u0007\u202E.local'), 'tv');
    expect(cleanName('  '), isNull);
  });
}
