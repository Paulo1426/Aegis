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

RAM, caché y batería, en tres pestañas. Sin root ni apps auxiliares: lo que Android reserva al sistema se resuelve abriendo la pantalla de Ajustes que corresponde.

| Función | Cómo | Límite |
|---|---|---|
| Liberar RAM | Se marcan las apps y el servicio de accesibilidad pulsa "Forzar detención" en cada una; las cerradas salen de la lista hasta que vuelvan a abrirse | La app cerrada no avisa hasta abrirla |
| Vaciar caché de todas las apps | Servicio de accesibilidad (opcional) que abre Ajustes app por app y pulsa "Borrar caché"; nunca "Borrar datos" | Depende del idioma y fabricante |
| Ahorro de energía (apagado/parcial/extremo) | Marca qué apps restringir según categoría y abre "Ahorro de batería" | El usuario lo activa |

La pestaña Caché lista solo las apps con más de 1 MB. El gráfico de cada pestaña y sus botones quedan fijos; solo se desliza la lista de apps. La caché y el consumo por app piden "Acceso a datos de uso". La RAM por app no se muestra: Android no deja medirla.

### Código

```
lib/
  services/
    optimizer_actions.dart    -> cerrar apps, borrar caché, abrir ajustes, niveles
    battery_usage.dart        -> tiempo en pantalla por app
  widgets/usage_card.dart     -> barra de cada pestaña
  screens/optimizer_screen.dart -> UI: RAM, caché y batería
```

## Módulo 3 — Limpiador de archivos (implementado)

Torta del almacenamiento (aplicaciones, videos, fotos, audio, documentos, sistema, libre; el detalle pide "Acceso a datos de uso") y fotos/videos de la galería (MediaStore) por 2 filtros: duplicados exactos (hash MD5 dentro de grupos del mismo tamaño) y pesados (≥50 MB). Cada archivo muestra miniatura y nombre (tocar la miniatura la amplía). Selección múltiple y borrado por lote; al borrar se elige papelera del sistema (recuperable) o borrado definitivo.

No cubre documentos ni carpetas de otras apps (solo lo que indexa la galería) — ver `ESPECIFICACION.md` para por qué y qué haría falta para ampliarlo.

### Código

```
lib/
  models/cleanable_file.dart
  services/file_cleaner_service.dart -> filtros + delete(toTrash:)
  screens/file_cleaner_screen.dart
```

## Stack

Flutter + Dart. `installed_apps` (listar/abrir ajustes de apps), `network_info_plus` + `dart_ping` (Módulo 1, este último ejecuta el binario `ping` del sistema vía proceso, no sockets crudos), `photo_manager` + `crypto` (Módulo 3).

## Requisitos Android

`minSdk 24`. Permisos: `INTERNET`, `ACCESS_WIFI_STATE`, `ACCESS_NETWORK_STATE`, `ACCESS_FINE_LOCATION` (Módulo 1), `QUERY_ALL_PACKAGES` (Módulo 2, vía `installed_apps`), `READ_MEDIA_IMAGES`/`READ_MEDIA_VIDEO`/`READ_EXTERNAL_STORAGE` (Módulo 3).

**Limitación comprobada (emulador Android 17):** "Forzar detención" funciona, pero el servicio de accesibilidad no recibe el botón "Borrar caché" de Ajustes y "Vaciar caché" termina sin borrar. No probado en teléfonos reales.
