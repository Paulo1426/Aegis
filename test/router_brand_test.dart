import 'package:escaneo_red/models/router_brand.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('sugiere las marcas cuya IP de fábrica coincide', () {
    expect(suggestRouterBrands('192.168.88.1').map((b) => b.name), [
      'MikroTik',
    ]);
    expect(
      suggestRouterBrands('192.168.1.1').map((b) => b.name),
      containsAll(['TP-Link', 'Netgear', 'Asus', 'Linksys']),
    );
  });

  test('sin IP o sin coincidencia no sugiere nada', () {
    expect(suggestRouterBrands(null), isEmpty);
    expect(suggestRouterBrands('10.0.0.1'), isEmpty);
  });
}
