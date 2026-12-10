/// Credenciales de fábrica más comunes por marca de router, para abrir su
/// panel de administración (ver ESPECIFICACION.md, Módulo 1: ahí sí se ven
/// los equipos conectados con su MAC y su nombre, algo que Android no deja
/// leer a una app de terceros). Si no coinciden, el usuario las escribe a
/// mano en el mismo campo.
class RouterBrand {
  const RouterBrand(this.name, this.gatewayIps, this.user, this.password);

  final String name;
  // Varias IPs típicas; se usa la primera para sugerir el campo.
  final List<String> gatewayIps;
  final String user;
  // '' = casilla en blanco (sin contraseña de fábrica).
  final String password;
}

const routerBrands = [
  RouterBrand('TP-Link', ['192.168.1.1', '192.168.0.1'], 'admin', 'admin'),
  RouterBrand('Netgear', ['192.168.1.1', '192.168.0.1'], 'admin', 'password'),
  RouterBrand('Asus', ['192.168.1.1'], 'admin', 'admin'),
  RouterBrand('D-Link', ['192.168.1.1', '192.168.0.1'], 'admin', ''),
  RouterBrand('Linksys', ['192.168.1.1'], 'admin', 'admin'),
  RouterBrand('Huawei', ['192.168.1.1', '192.168.3.1'], 'admin', 'admin1234'),
  RouterBrand('Tenda', ['192.168.0.1'], 'admin', 'admin'),
  RouterBrand('MikroTik', ['192.168.88.1'], 'admin', ''),
  RouterBrand('Zyxel', ['192.168.1.1'], 'admin', '1234'),
  RouterBrand('Vodafone (EasyBox)', ['192.168.1.1'], 'admin', 'vodafone'),
];

/// Marcas cuya IP de fábrica coincide con [ip] (p. ej. la detectada como
/// puerta de enlace), para sugerirlas primero. Vacía si no hay IP o no
/// coincide ninguna.
List<RouterBrand> suggestRouterBrands(String? ip) {
  if (ip == null) return const [];
  return routerBrands.where((b) => b.gatewayIps.contains(ip)).toList();
}
