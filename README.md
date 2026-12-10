# 🛡️ Aegis

<p align="center">
  <img src="https://github.com/Paulo1426/Aegis/raw/main/assets/aegis_logo.png" alt="Logo de Aegis" width="200">
</p>

<h3 align="center">Revisa tu red, optimiza tu teléfono y libera espacio.</h3>

Aegis es una aplicación para Android que reúne tres herramientas: ver qué equipos hay en tu WiFi, cerrar apps y revisar el consumo del teléfono, y encontrar los archivos que ocupan tu almacenamiento.

**Escanea. Optimiza. Limpia.**

---

## 📥 Descargar Aegis

Aegis no está publicada en las tiendas oficiales. Puedes descargar e instalar la última versión directamente desde GitHub.

<p align="center">
  <a href="https://github.com/Paulo1426/Aegis/releases/download/apk-latest/aegis_v_1.0.0.apk">
    <strong>⬇️ DESCARGAR AEGIS PARA ANDROID (APK)</strong>
  </a>
</p>

<p align="center">
  <img src="https://api.qrserver.com/v1/create-qr-code/?size=220x220&data=https%3A%2F%2Fgithub.com%2FPaulo1426%2FAegis%2Freleases%2Fdownload%2Fapk-latest%2Faegis_v_1.0.0.apk" alt="Código QR para descargar el APK de Aegis" width="220">
  <br>
  <em>Escanea el código QR para descargar el APK</em>
</p>

### ¿Cómo instalarlo?

1. Descarga el archivo APK desde tu teléfono Android.
2. Abre el archivo descargado.
3. Si Android lo solicita, permite la instalación desde esa fuente.
4. Completa la instalación y abre Aegis.

**Si no puedes activar la accesibilidad** (Android 13 o superior la bloquea en apps instaladas fuera de la tienda): ve a **Ajustes → Aplicaciones → Aegis → ⋮ → Permitir ajustes restringidos** y vuelve a intentarlo.

Consulta también las [últimas versiones de Aegis](https://github.com/Paulo1426/Aegis/releases/tag/apk-latest).

---

## 📡 Escaneo de red

Barre tu propia red WiFi y muestra, de cada equipo que responde:

- Dirección IP y tiempo de respuesta.
- Nombre, cuando el equipo lo publica.
- Sistema operativo **estimado** (Windows, Android/Linux/iOS o equipo de red).

Úsalo solo en redes tuyas o en las que tengas permiso. No obtiene la dirección MAC: Android 10 o superior no lo permite.

**Administrar router:** desde el ícono del router en la barra superior, Aegis detecta la IP de la puerta de enlace y abre el panel web del router en el navegador — ahí sí se ven todos los equipos con su MAC y su nombre. Incluye el usuario y la contraseña de fábrica de las marcas más comunes (TP-Link, Netgear, Asus, D-Link, Linksys, Huawei, Tenda, MikroTik, Zyxel, Vodafone/EasyBox); si no coinciden con tu router, se escriben a mano en el mismo campo.

---

## ⚡ Optimizador

Tres pestañas, cada una con su gráfico y su lista de apps:

| Pestaña | Qué hace |
|---|---|
| **RAM** | Marcas las apps y Aegis pulsa "Forzar detención" en cada una. Las cerradas salen de la lista hasta que vuelvan a abrirse. |
| **Caché** | Muestra las apps con más de 1 MB de caché y permite pedir su borrado. |
| **Batería** | Uso de las apps en las últimas 6 horas y tres modos de ahorro (apagado, parcial y extremo). |

> Una app detenida deja de avisar (mensajes, alarmas) hasta que la vuelvas a abrir.

---

## 🧹 Limpiador de archivos

- **Gráfico de torta** del almacenamiento: aplicaciones, videos, fotos, audio, documentos, sistema y espacio libre.
- **Toca una categoría** para ver sus archivos (o tus apps instaladas) ordenados por tamaño.
- **Grandes y duplicados:** encuentra fotos y videos pesados o repetidos.
- **Borrado con elección:** papelera (recuperable) o eliminación definitiva.

---

## 📱 Así se ve

<div align="center">

<table>
<tr>
<td align="center"><img src="https://github.com/Paulo1426/Aegis/raw/main/docs/capturas/menu.png" alt="Menú principal" width="230"><br><sub><b>Menú principal</b></sub></td>
<td align="center"><img src="https://github.com/Paulo1426/Aegis/raw/main/docs/capturas/optimizador.png" alt="Optimizador, pestaña Batería" width="230"><br><sub><b>Optimizador</b></sub></td>
<td align="center"><img src="https://github.com/Paulo1426/Aegis/raw/main/docs/capturas/limpiador.png" alt="Gráfico del almacenamiento" width="230"><br><sub><b>Limpiador de archivos</b></sub></td>
<td align="center"><img src="https://github.com/Paulo1426/Aegis/raw/main/docs/capturas/router.png" alt="Administrar router" width="230"><br><sub><b>Administrar router</b></sub></td>
</tr>
</table>

</div>

---

## 🔐 Permisos que pide y para qué

La primera vez que abres la app aparece una pantalla para concederlos. Los que omitas se piden al usar cada función.

| Permiso | Para qué |
|---|---|
| Ubicación | Android lo exige para leer los datos de la red WiFi. |
| Fotos y videos | Buscar archivos grandes o duplicados. |
| Acceso a datos de uso | Tamaños, caché y tiempo de uso de las apps. |
| Acceso a todos los archivos | Listar y borrar audio y documentos. |
| Accesibilidad | Pulsar "Forzar detención" y "Borrar caché" en Ajustes cuando tú lo pides. |

---

## ⚠️ Limitaciones conocidas

- **"Vaciar caché" puede no borrar nada.** En un emulador con Android 17 el servicio no recibe el botón "Borrar caché".
- Android no deja ver cuánta RAM ni cuánta batería gasta cada app. La pestaña Batería muestra tiempo de uso.
- Los botones de Ajustes se buscan por su texto en español o inglés.
- La versión actual se ha probado en un emulador; en teléfonos reales los resultados pueden variar.

---

## 📲 Plataforma

Android 7.0 o superior.

---

## 🛠️ Para desarrolladores

Hecha con Flutter y Dart, más un canal nativo en Kotlin. Alcance, decisiones y mecanismos exactos en [`ESPECIFICACION.md`](./ESPECIFICACION.md).

```
lib/
  screens/    menú, escaneo, optimizador, limpiador y categorías
  services/   red, acciones del optimizador, almacenamiento y borrado
  widgets/    gráficos, diálogos y estilo "liquid glass"
android/app/src/main/kotlin/
  MainActivity.kt         canal nativo aegis/ram
  CacheCleanerService.kt  servicio de accesibilidad
```

Dependencias principales: `installed_apps`, `network_info_plus`, `dart_ping`, `photo_manager`, `crypto` y `url_launcher`.

```bash
flutter pub get
flutter test
flutter build apk --release --split-per-abi --obfuscate --split-debug-info=build/symbols
```

El build de release ofusca el código y recorta lo que no se usa (`minifyEnabled`/`shrinkResources` en `android/app/build.gradle.kts`) y genera un APK por arquitectura en vez de uno universal. Guarda `build/symbols/` aparte: hace falta para leer los stack traces de un APK ofuscado.
