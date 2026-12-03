# Escaneo de Red WiFi — Proyecto Ciberseguridad

App móvil (Flutter) para descubrir y listar dispositivos conectados a una red WiFi local. Tema visual: Liquid Glass (ver `lib/theme/liquid_glass_theme.dart` y `lib/widgets/liquid_glass/`).

## Alcance (lo que SÍ hace)

Todo dato viene de la capa de red local, nunca del dispositivo remoto en sí (eso requeriría malware, fuera de alcance y fuera de la ley sin consentimiento).

| Dato | Cómo se obtiene |
|---|---|
| IP del dispositivo | Barrido de la subred (ping sweep / ARP) |
| MAC address | Tabla ARP del sistema |
| Fabricante (vendor) | Lookup de OUI (primeros 3 bytes de la MAC) contra base de datos IEEE |
| Hostname | Resolución mDNS/NetBIOS si el dispositivo lo anuncia |
| Sistema operativo (estimado) | Fingerprint pasivo: TTL, tamaño de ventana TCP, orden de opciones TCP |
| Estado conexión | Último ping exitoso / tiempo de respuesta |
| Uso de ancho de banda (opcional) | Solo si se corre desde el router (SNMP/API del router), no desde un celular en la red |

## Fuera de alcance (explícitamente excluido)

Número de teléfono, correos, apps de mensajería, contenido de tráfico cifrado (HTTPS). Ninguno de estos es observable desde la red sin comprometer el dispositivo de la otra persona; implementarlo sería spyware, no un proyecto de clase.

## Arquitectura sugerida

```
lib/
  models/      -> Device (ip, mac, vendor, hostname, osGuess, lastSeen)
  services/    -> NetworkScanner (ARP/ping sweep), OuiLookupService, OsFingerprintService
  providers/   -> ScanProvider (estado del escaneo, lista de dispositivos)
  screens/     -> DeviceListScreen, DeviceDetailScreen
  widgets/     -> liquid_glass/ (tema), tarjetas de dispositivo
  theme/       -> liquid_glass_theme.dart
```

## Stack

- Flutter + Dart.
- Escaneo: paquete `network_tools` o `dart:io` RawSocket para ARP/ping; en Android, permiso `ACCESS_WIFI_STATE` + `CHANGE_WIFI_STATE`.
- Base OUI: archivo local `oui.json` (snapshot de IEEE, no requiere red).
- Persistencia opcional: SQLite/Hive para historial de dispositivos vistos.

## Permisos Android requeridos

`ACCESS_WIFI_STATE`, `ACCESS_NETWORK_STATE`, `CHANGE_WIFI_STATE`, `ACCESS_FINE_LOCATION` (Android exige location permission para listar redes/ARP en versiones recientes).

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
