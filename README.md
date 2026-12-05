# Aegis

App móvil (Flutter) de ciberseguridad con tres módulos. Detalle completo de alcance, decisiones y mecanismos exactos: [`ESPECIFICACION.md`](./ESPECIFICACION.md).

Los 3 módulos fueron probados en un celular real (Android), no solo con `flutter analyze`: ping sweep real detectando equipos de la red, lista de apps instaladas real, y filtros antiguos/duplicados/grandes corriendo sobre la galería real del equipo.

## Módulo 1 — Escaneo de red WiFi (implementado, básico)

Ping sweep de tu propia subred WiFi (asume /24): IP, si respondió, RTT y SO estimado por TTL de la respuesta ICMP (heurística de 3 cubetas: Windows~128 / Unix-Android-iOS~64 / equipo de red~255 — no distingue Android de un Linux de escritorio, ambos arrancan en TTL 64).

El nombre de cada equipo se pregunta por mDNS, NetBIOS y DNS inverso (muchos celulares no publican ninguno). Funciona en cualquier WiFi a la que estés conectado, pero solo barre tu bloque /24; en redes que no son tuyas hace falta permiso. MAC y fabricante (OUI) quedan **sin implementar**: Android 10+ bloquea la tabla ARP a apps de terceros sin root, así que no hay forma confiable de obtener la MAC de otro dispositivo desde el celular. Nada de esto toca número de teléfono, correos ni apps de mensajería de nadie — eso sería spyware y queda fuera de alcance del proyecto. Detalle completo: [`ESPECIFICACION.md`](./ESPECIFICACION.md).

### Código

```
lib/
  models/device.dart            -> Device, guessOsFromTtl()
  services/network_scanner.dart  -> NetworkScanner.scan() (ping sweep)
  providers/scan_provider.dart   -> ScanProvider (ChangeNotifier)
  screens/device_list_screen.dart, home_menu_screen.dart
```

## Módulo 2 — Optimizador del dispositivo (implementado)

RAM, caché, datos de fondo/suspensión y desactivar apps. Sin root forzoso, dos rutas según privilegio:

- **Con [Shizuku](https://shizuku.rikka.app/) autorizado**: la app ejecuta el comando sola, sin diálogos extra por app. Shizuku necesita, una vez, opciones de desarrollador + depuración inalámbrica pareada (o root) — ese paso es siempre manual, la app solo invita a hacerlo.
- **Sin Shizuku**: Android no da API pública a apps de terceros para tocar RAM/caché/apps de otra app; la pantalla solo abre el lugar correcto de Ajustes y el usuario confirma él mismo.

| Función | Con Shizuku | Sin Shizuku |
|---|---|---|
| Liberar RAM | `am kill <pkg>` por app | `ActivityManager.killBackgroundProcesses` (API pública, sin diálogo) |
| Vaciar caché de todas las apps | `pm trim-caches <bytes>` | Servicio de accesibilidad (opcional) que abre Ajustes app por app y pulsa "Borrar caché"; nunca "Borrar datos" |
| Ahorro de energía (apagado/parcial/extremo) | `cmd netpolicy` — restringe datos de fondo por app según categoría (social/ofimática/multimedia exentas en parcial, solo social en extremo) | Ajustes de la app, usuario togglea "Restringir datos en segundo plano" |
| Desactivar / reactivar apps | `pm disable-user --user 0 <pkg>` / `pm enable` (reversible, no borra datos; bloqueado para apps esenciales) | Ficha de la app en Ajustes; Android solo ofrece "Desactivar" en apps preinstaladas |

Pendiente (especificado, no implementado): suspensión profunda por app elegida.

### Código

```
lib/
  services/
    shizuku_service.dart     -> ping/checkPermission/requestPermission/run (shizuku_api_plugin)
    optimizer_actions.dart    -> decide rama Shizuku vs manual por acción
  widgets/shizuku_banner.dart -> banner de estado, compartido
  screens/
    optimizer_screen.dart     -> UI: RAM, caché, desactivar apps, lista de apps
    power_saving_screen.dart  -> UI: niveles de ahorro de energía
```

El Optimizador muestra barras de RAM (usada / disponible) y almacenamiento (usado / caché / disponible). La caché solo se mide con el permiso especial "Acceso a datos de uso".

## Módulo 3 — Limpiador de archivos (implementado)

Fotos/videos de la galería (MediaStore) por 3 filtros: antiguos (+10 meses), duplicados exactos (hash MD5 dentro de grupos del mismo tamaño) y pesados (≥50 MB). Cada archivo muestra miniatura y nombre (tocar la miniatura la amplía). Selección múltiple y borrado por lote, con un switch para elegir papelera del sistema (recuperable) o borrado definitivo — un solo diálogo de confirmación del sistema por lote en ambos casos.

No cubre documentos ni carpetas de otras apps (solo lo que indexa la galería) — ver `ESPECIFICACION.md` para por qué y qué haría falta para ampliarlo.

### Código

```
lib/
  models/cleanable_file.dart
  services/file_cleaner_service.dart -> filtros + delete(toTrash:)
  screens/file_cleaner_screen.dart
```

## Stack

Flutter + Dart. `installed_apps` (listar/abrir ajustes de apps), `shizuku_api_plugin` (shell privilegiado sin root), `network_info_plus` + `dart_ping` (Módulo 1, este último ejecuta el binario `ping` del sistema vía proceso, no sockets crudos), `photo_manager` + `crypto` (Módulo 3).

## Requisitos Android

`minSdk 24` (lo exige Shizuku). Permisos: `INTERNET`, `ACCESS_WIFI_STATE`, `ACCESS_NETWORK_STATE`, `ACCESS_FINE_LOCATION` (Módulo 1), `QUERY_ALL_PACKAGES` (Módulo 2, vía `installed_apps`), `READ_MEDIA_IMAGES`/`READ_MEDIA_VIDEO`/`READ_EXTERNAL_STORAGE` (Módulo 3). Para la rama con privilegios del optimizador: app [Shizuku](https://shizuku.rikka.app/) instalada + depuración inalámbrica pareada una vez (o root).
