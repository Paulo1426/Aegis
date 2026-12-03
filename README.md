# Aegis

App móvil (Flutter) de ciberseguridad con dos módulos. Detalle completo de alcance, decisiones y mecanismos exactos: [`ESPECIFICACION.md`](./ESPECIFICACION.md).

## Módulo 1 — Escaneo de red WiFi (implementado, básico)

Ping sweep de tu propia subred WiFi (asume /24): IP, si respondió, RTT y SO estimado por TTL de la respuesta ICMP (heurística de 3 cubetas: Windows~128 / Unix-Android-iOS~64 / equipo de red~255 — no distingue Android de un Linux de escritorio, ambos arrancan en TTL 64).

MAC, fabricante (OUI) y hostname quedan **sin implementar**: Android 10+ bloquea la tabla ARP a apps de terceros sin root, así que no hay forma confiable de obtener la MAC de otro dispositivo desde el celular. Nada de esto toca número de teléfono, correos ni apps de mensajería de nadie — eso sería spyware y queda fuera de alcance del proyecto. Detalle completo: [`ESPECIFICACION.md`](./ESPECIFICACION.md).

### Código

```
lib/
  models/device.dart            -> Device, guessOsFromTtl()
  services/network_scanner.dart  -> NetworkScanner.scan() (ping sweep)
  providers/scan_provider.dart   -> ScanProvider (ChangeNotifier)
  screens/device_list_screen.dart, home_menu_screen.dart
```

## Módulo 2 — Optimizador del dispositivo (implementado)

RAM, caché, datos de fondo/suspensión y desinstalar apps. Sin root forzoso, dos rutas según privilegio:

- **Con [Shizuku](https://shizuku.rikka.app/) autorizado**: la app ejecuta el comando sola, sin diálogos extra por app. Shizuku necesita, una vez, opciones de desarrollador + depuración inalámbrica pareada (o root) — ese paso es siempre manual, la app solo invita a hacerlo.
- **Sin Shizuku**: Android no da API pública a apps de terceros para tocar RAM/caché/apps de otra app; la pantalla solo abre el lugar correcto de Ajustes y el usuario confirma él mismo.

| Función | Con Shizuku | Sin Shizuku |
|---|---|---|
| Liberar RAM | `am kill <pkg>` por app | No hay ruta manual equivalente |
| Vaciar caché de todas las apps | `pm trim-caches <bytes>` | Abrir Ajustes de almacenamiento de cada app, el usuario toca "Borrar caché" |
| Desinstalar | `pm uninstall -k --user 0 <pkg>` (igual a adb) | Diálogo de desinstalar del sistema; en apps de sistema puede ofrecer solo "Desactivar" |

Pendiente (especificado, no implementado): ahorro de energía por niveles (parcial/extremo) y suspensión profunda por app — necesitan reflexión a `NetworkPolicyManager`/`IDeviceIdleController` vía Shizuku.

### Código

```
lib/
  services/
    shizuku_service.dart     -> ping/checkPermission/requestPermission/run (shizuku_api_plugin)
    optimizer_actions.dart    -> decide rama Shizuku vs manual por acción
  screens/
    optimizer_screen.dart     -> UI: estado Shizuku, lista de apps, RAM/caché/desinstalar
```

## Stack

Flutter + Dart. `installed_apps` (listar/desinstalar/abrir ajustes de apps), `shizuku_api_plugin` (shell privilegiado sin root), `network_info_plus` + `dart_ping` (Módulo 1, este último ejecuta el binario `ping` del sistema vía proceso, no sockets crudos).

## Requisitos Android

`minSdk 24` (lo exige Shizuku). Permisos: `INTERNET`, `ACCESS_WIFI_STATE`, `ACCESS_NETWORK_STATE`, `ACCESS_FINE_LOCATION` (Módulo 1), `QUERY_ALL_PACKAGES` (Módulo 2, vía `installed_apps`). Para la rama con privilegios del optimizador: app [Shizuku](https://shizuku.rikka.app/) instalada + depuración inalámbrica pareada una vez (o root).
