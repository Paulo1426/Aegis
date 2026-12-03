# Escaneo de Red WiFi — Proyecto Ciberseguridad

App móvil (Flutter) para descubrir y listar dispositivos conectados a una red WiFi local. Tema visual: Liquid Glass (ver `lib/theme/liquid_glass_theme.dart` y `lib/widgets/liquid_glass/`).

## Alcance (lo que SÍ hace)

Todo dato viene de la capa de red local, nunca del dispositivo remoto en sí (eso requeriría malware, fuera de alcance y fuera de la ley sin consentimiento).

| Dato | Cómo se obtiene | Estado |
|---|---|---|
| IP del dispositivo | Barrido de la subred (ping sweep) | **Implementado** |
| Estado conexión / RTT | Resultado del ping (`dart_ping`, shell al binario `ping` del sistema) | **Implementado** |
| Sistema operativo (estimado) | TTL de la respuesta ICMP, heurística de 3 cubetas (Windows~128 / Unix~64 / red~255) | **Implementado, basto** — no distingue Linux/Android/macOS/iOS entre sí (todos TTL 64) |
| MAC address | Tabla ARP del sistema | **No implementado** — Android 10+ bloquea `/proc/net/arp` a apps de terceros sin root; sin MAC no hay vendor/OUI tampoco |
| Fabricante (vendor) | OUI de la MAC | **Bloqueado**, depende de MAC |
| Hostname | mDNS/NetBIOS | **Pendiente** — PTR reverso por mDNS es viable en teoría (RFC 6762 §12) pero no se verificó que el paquete usado lo expusiera; se deja para una iteración futura en vez de improvisarlo |
| Uso de ancho de banda (opcional) | SNMP/API del router | Fuera de esta app (solo desde el router) |

Fingerprint TCP activo (orden de opciones, ventana) tampoco es posible: `dart:io` no expone sockets crudos, y eso también requeriría root en Android.

## Fuera de alcance (explícitamente excluido)

Número de teléfono, correos, apps de mensajería, contenido de tráfico cifrado (HTTPS). Ninguno de estos es observable desde la red sin comprometer el dispositivo de la otra persona; implementarlo sería spyware, no un proyecto de clase.

## Arquitectura (implementada)

```
lib/
  models/      -> device.dart: Device (ip, reachable, rtt, ttl, osGuess, lastSeen), guessOsFromTtl()
  services/    -> network_scanner.dart: NetworkScanner.scan() (ping sweep por tandas de 24)
  providers/   -> scan_provider.dart: ScanProvider (ChangeNotifier, sin paquete externo)
  screens/     -> device_list_screen.dart, home_menu_screen.dart (entrada a los 2 módulos)
  widgets/     -> liquid_glass/ (tema, aún no integrado a estas pantallas)
```

MAC/vendor/hostname no tienen servicio propio todavía (ver tabla de arriba): no hay `OuiLookupService` ni `OsFingerprintService` por ahora, solo la heurística de TTL dentro de `device.dart`.

## Stack

- Flutter + Dart.
- Escaneo: `dart_ping` (shell al binario `ping` del sistema — por eso sí se obtiene TTL, aunque no haya sockets crudos), `network_info_plus` para la IP WiFi propia.
- Sin persistencia todavía: la lista vive solo en memoria durante la sesión de escaneo.

## Permisos Android requeridos (ya en el manifest)

`INTERNET`, `ACCESS_WIFI_STATE`, `ACCESS_NETWORK_STATE`, `ACCESS_FINE_LOCATION` (Android 10+ exige location permission para leer IP/subred WiFi; se pide en runtime con `permission_handler` al tocar "Escanear").

## Shortcut tomado

`NetworkScanner.hostsForSubnet()` asume máscara /24 y barre solo el último octeto (`x.y.z.1`–`x.y.z.254`). Cubre el caso normal de router doméstico. Si la red real usa otra máscara, ampliar leyendo `NetworkInfo().getWifiSubmask()` y calculando el rango real.

## Consideración ética/legal

Escanear tu propia red doméstica es legal. Documentar en el informe de clase: alcance limitado a metadatos de capa de red, sin acceso a contenido de dispositivos ajenos, y por qué (ley de privacidad + imposibilidad técnica sin malware).

## Módulo 2: Optimización del dispositivo

Decisión: compatible con Play Store, sin root forzoso. Dos modos según privilegio disponible:

- **Con Shizuku autorizado**: app pide al usuario un permiso de Shizuku (un diálogo de aceptar, igual a un permiso normal, una vez que el servicio Shizuku ya corre) y ejecuta la acción sola, sin más confirmaciones por app.
- **Sin Shizuku**: Android no da API pública a una app de terceros para tocar RAM/caché/datos de fondo/apps de otra app. La app solo abre la pantalla de sistema correcta y pide al usuario que toque el botón él mismo; no puede borrar datos ni desactivar nada por su cuenta en este modo (`CLEAR_APP_CACHE`, `CLEAR_APP_USER_DATA` y deshabilitar otro paquete son permisos de firma/sistema, inalcanzables sin Shizuku/root).

**Pre-requisito de Shizuku, siempre manual la primera vez**: opciones de desarrollador activas + depuración inalámbrica pareada una vez (o root). Sin ese paso el servicio Shizuku no arranca y la app cae siempre al modo "sin Shizuku". El mensaje de la app debe invitar a activarlo, nunca prometer que lo hace la app misma.

| Función | Con Shizuku (automático) | Sin Shizuku (usuario confirma) |
|---|---|---|
| Liberar RAM | `ActivityManager.killBackgroundProcesses(pkg)` por app elegida | Igual — es permiso normal, no depende de Shizuku. **Nota para el informe**: en Android moderno el sistema ya gestiona la RAM mejor que un killer externo; esto es mayormente efecto placebo, documentarlo con honestidad |
| Borrar caché de una app o de todas | Reflexión a `IPackageManager.deleteApplicationCacheFiles(pkg, observer)` (hidden API, protegida por `CLEAR_APP_CACHE`, que el UID shell de Shizuku sí tiene) — borra solo caché, no datos, igual que el modo root de 1Tap Cleaner | Intent `Settings.ACTION_APPLICATION_DETAILS_SETTINGS` por app, usuario toca "Borrar caché" él mismo |
| Ahorro de energía (parcial/extremo) | Reflexión a `NetworkPolicyManager.setUidPolicy()` por UID de cada app a restringir, según categoría (`ApplicationInfo.category`) | Intent `Settings.ACTION_APPLICATION_DETAILS_SETTINGS`, usuario togglea "Restringir datos en segundo plano" |
| Suspensión profunda (apps elegidas) | Reflexión a `IDeviceIdleController` / `AppStandbyInfo` para forzar bucket "restricted" | Intent `Settings.ACTION_APPLICATION_DETAILS_SETTINGS` (batería), usuario la pasa a "Restringida" |
| Desinstalar bloatware | `pm uninstall -k --user 0 <pkg>` vía el shell de Shizuku, automático tras elegir app + confirmar en tu UI | Intent `Intent.ACTION_UNINSTALL_PACKAGE`; si es app de sistema preinstalada, Android solo ofrece "Desactivar" y lo hace el usuario, no la app |

No se agrega AccessibilityService para auto-tocar botones de Ajustes (lo que usan algunos cleaners sin Shizuku): riesgo real de rechazo/baneo en Play Store por política de uso de accesibilidad. Queda fuera salvo que lo pidas explícitamente.

### Permisos / dependencias adicionales

`QUERY_ALL_PACKAGES` (listar apps instaladas, Android 11+), `KILL_BACKGROUND_PROCESSES` (normal, sin diálogo). Paquete `flutter_shizuku` o canal nativo propio sobre `dev.rikka.shizuku:api` + `dev.rikka.shizuku:provider` para la rama con Shizuku.

### Arquitectura (añade a la de Módulo 1)

```
lib/
  models/      -> AppInfo (package, label, icon, category, isSystem, cacheSize)
  services/    -> InstalledAppsService
                   ShizukuService (estado del servicio, pedir permiso, wrappers reflexión)
                   OptimizerActions (decide rama Shizuku/manual y ejecuta o abre Settings)
  screens/     -> OptimizerHomeScreen, ShizukuSetupScreen (guía activar dev options + Shizuku),
                   AppCategoryPickerScreen (ahorro/suspensión), UninstallPickerScreen
```
