package com.example.escaneo_red

import android.accessibilityservice.AccessibilityService
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.Toast

// Android marca como "detenida" a una app forzada y quita la marca cuando
// vuelve a abrirse. Una app desinstalada cuenta como detenida.
fun Context.isStopped(pkg: String): Boolean = try {
    packageManager.getApplicationInfo(pkg, 0).flags and ApplicationInfo.FLAG_STOPPED != 0
} catch (e: PackageManager.NameNotFoundException) {
    true
}

// Borra cache o fuerza la detencion sin root: abre la ficha de cada app en
// Ajustes y pulsa los botones como lo haria el usuario. Solo actua durante una
// limpieza pedida desde la app y solo sobre ventanas de Ajustes.
class CacheCleanerService : AccessibilityService() {
    private val handler = Handler(Looper.getMainLooper())
    private val queue = ArrayDeque<String>()
    private var total = 0
    private var done = 0
    private var deadline = 0L
    private var forceStop = false
    private var current = ""
    // Ya se pulso "Almacenamiento" (cache) o "Forzar detencion" (cierre).
    private var firstTapped = false
    private var seenSettings = false
    private var foreignTicks = 0
    private val tick = Runnable { step() }
    private val advance = Runnable { next() }

    override fun onServiceConnected() {
        // Autocomprobacion: nunca debe haber una etiqueta que no sea de cache.
        check(CLEAR_CACHE.all { "cach" in it })
        instance = this
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {}

    override fun onInterrupt() {}

    override fun onDestroy() {
        handler.removeCallbacks(tick)
        handler.removeCallbacks(advance)
        instance = null
        super.onDestroy()
    }

    fun start(packages: List<String>, forceStop: Boolean) {
        handler.removeCallbacks(tick)
        handler.removeCallbacks(advance)
        queue.clear()
        queue.addAll(packages)
        this.forceStop = forceStop
        total = packages.size
        done = 0
        seenSettings = false
        next()
    }

    private fun summary() =
        if (forceStop) "Apps cerradas: $done de $total" else "Cache borrada en $done de $total apps"

    private fun next() {
        val pkg = queue.removeFirstOrNull()
        if (pkg == null) {
            finish(summary())
            packageManager.getLaunchIntentForPackage(packageName)?.let {
                startActivity(it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }
            return
        }
        current = pkg
        firstTapped = false
        foreignTicks = 0
        deadline = SystemClock.uptimeMillis() + APP_TIMEOUT
        startActivity(
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", pkg, null),
            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK),
        )
        handler.postDelayed(tick, 500)
    }

    private fun step() {
        val root = rootInActiveWindow
        val front = root?.packageName?.toString()
        if (root != null && front == SETTINGS) {
            seenSettings = true
            foreignTicks = 0
            if (if (forceStop) stopApp(root) else clearCache(root)) {
                done++
                handler.postDelayed(advance, 350)
                return
            }
        } else if (seenSettings && front != null && ++foreignTicks >= 3) {
            // El usuario salio de Ajustes (Inicio, otra app): se detiene.
            finish("Limpieza detenida. ${summary()}")
            return
        }
        if (SystemClock.uptimeMillis() > deadline) next() else handler.postDelayed(tick, 250)
    }

    // true cuando la cache de la app actual quedo borrada.
    private fun clearCache(root: AccessibilityNodeInfo): Boolean {
        if (!firstTapped) {
            val storage = find(root, STORAGE)
            if (storage == null) {
                scrollable(root)?.performAction(AccessibilityNodeInfo.ACTION_SCROLL_FORWARD)
            }
            firstTapped = tap(storage)
            return false
        }
        val button = find(root, CLEAR_CACHE)
        // Deshabilitado puede ser "aun calculando": se espera al plazo.
        return button != null && button.isEnabled &&
            button.performAction(AccessibilityNodeInfo.ACTION_CLICK)
    }

    // true cuando Android confirma que la app actual quedo detenida.
    private fun stopApp(root: AccessibilityNodeInfo): Boolean {
        if (isStopped(current)) return true
        if (!firstTapped) {
            // Sin desplazar: el boton esta arriba o fijo, y bajar lo ocultaria.
            firstTapped = tap(find(root, FORCE_STOP))
        } else if (find(root, CANCEL) != null) {
            // Con "Cancelar" a la vista es el dialogo y no la ficha de la app.
            val accept = root.findAccessibilityNodeInfosByViewId("android:id/button1")
                .firstOrNull() ?: find(root, ACCEPT)
            accept?.performAction(AccessibilityNodeInfo.ACTION_CLICK)
        }
        return false
    }

    private fun tap(node: AccessibilityNodeInfo?) =
        node != null && node.isEnabled &&
            node.performAction(AccessibilityNodeInfo.ACTION_CLICK)

    private fun finish(message: String) {
        handler.removeCallbacks(tick)
        handler.removeCallbacks(advance)
        queue.clear()
        Toast.makeText(this, message, Toast.LENGTH_LONG).show()
    }

    // Texto EXACTO (sin distinguir mayusculas): "Borrar datos" nunca coincide.
    // Se recorre el arbol porque las pantallas Compose (Ajustes en Android
    // reciente) no responden a findAccessibilityNodeInfosByText.
    private fun find(node: AccessibilityNodeInfo, labels: List<String>): AccessibilityNodeInfo? {
        // Sin refrescar, Android entrega la copia de antes de que cargara la pantalla.
        node.refresh()
        if (node.text?.toString()?.trim()?.lowercase() in labels) {
            val target = generateSequence(node) { it.parent }.take(4)
                .firstOrNull { it.isClickable }
            if (target != null) return target
        }
        for (i in 0 until node.childCount) {
            val found = node.getChild(i)?.let { find(it, labels) }
            if (found != null) return found
        }
        return null
    }

    private fun scrollable(node: AccessibilityNodeInfo): AccessibilityNodeInfo? {
        if (node.isScrollable) return node
        for (i in 0 until node.childCount) {
            val found = node.getChild(i)?.let { scrollable(it) }
            if (found != null) return found
        }
        return null
    }

    companion object {
        // null mientras el usuario no active el servicio en Accesibilidad.
        var instance: CacheCleanerService? = null
            private set

        private const val SETTINGS = "com.android.settings"
        private const val APP_TIMEOUT = 5000L

        // shortcut: etiquetas en espanol e ingles de Android puro y Samsung;
        // agregar las de otros idiomas o fabricantes si no las encuentra.
        private val STORAGE = listOf(
            "almacenamiento y caché",
            "almacenamiento y memoria caché",
            "almacenamiento",
            "storage & cache",
            "storage",
        )
        private val CLEAR_CACHE = listOf(
            "borrar caché",
            "borrar memoria caché",
            "borrar la caché",
            "vaciar caché",
            "eliminar caché",
            "clear cache",
        )
        private val FORCE_STOP = listOf(
            "forzar detención",
            "forzar la detención",
            "forzar cierre",
            "forzar el cierre",
            "force stop",
        )
        private val CANCEL = listOf("cancelar", "cancel")
        private val ACCEPT = listOf("aceptar", "ok") + FORCE_STOP
    }
}
