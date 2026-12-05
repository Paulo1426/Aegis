package com.example.escaneo_red

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.SystemClock
import android.provider.Settings
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import android.widget.Toast

// Borra cache sin root ni Shizuku: abre la ficha de cada app en Ajustes y pulsa
// "Almacenamiento" y "Borrar cache" como lo haria el usuario. Solo actua durante
// una limpieza pedida desde la app y solo sobre ventanas de Ajustes.
class CacheCleanerService : AccessibilityService() {
    private val handler = Handler(Looper.getMainLooper())
    private val queue = ArrayDeque<String>()
    private var total = 0
    private var cleared = 0
    private var deadline = 0L
    private var storageOpened = false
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

    fun start(packages: List<String>) {
        handler.removeCallbacks(tick)
        handler.removeCallbacks(advance)
        queue.clear()
        queue.addAll(packages)
        total = packages.size
        cleared = 0
        seenSettings = false
        next()
    }

    private fun next() {
        val pkg = queue.removeFirstOrNull()
        if (pkg == null) {
            finish("Cache borrada en $cleared de $total apps")
            packageManager.getLaunchIntentForPackage(packageName)?.let {
                startActivity(it.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
            }
            return
        }
        storageOpened = false
        foreignTicks = 0
        deadline = SystemClock.uptimeMillis() + APP_TIMEOUT
        startActivity(
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.fromParts("package", pkg, null),
            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TASK),
        )
        handler.postDelayed(tick, 800)
    }

    private fun step() {
        val root = rootInActiveWindow
        val front = root?.packageName?.toString()
        if (root != null && front == SETTINGS) {
            seenSettings = true
            foreignTicks = 0
            if (storageOpened) {
                val button = find(root, CLEAR_CACHE)
                // Deshabilitado puede ser "aun calculando": se espera al plazo.
                if (button != null && button.isEnabled &&
                    button.performAction(AccessibilityNodeInfo.ACTION_CLICK)
                ) {
                    cleared++
                    handler.postDelayed(advance, 600)
                    return
                }
            } else {
                val storage = find(root, STORAGE)
                if (storage != null) {
                    storageOpened = storage.performAction(AccessibilityNodeInfo.ACTION_CLICK)
                } else {
                    scrollable(root)?.performAction(AccessibilityNodeInfo.ACTION_SCROLL_FORWARD)
                }
            }
        } else if (seenSettings && front != null && ++foreignTicks >= 3) {
            // El usuario salio de Ajustes (Inicio, otra app): se detiene.
            finish("Limpieza detenida: $cleared apps borradas")
            return
        }
        if (SystemClock.uptimeMillis() > deadline) next() else handler.postDelayed(tick, 400)
    }

    private fun finish(message: String) {
        handler.removeCallbacks(tick)
        handler.removeCallbacks(advance)
        queue.clear()
        Toast.makeText(this, message, Toast.LENGTH_LONG).show()
    }

    // Texto EXACTO (sin distinguir mayusculas): "Borrar datos" nunca coincide.
    private fun find(root: AccessibilityNodeInfo, labels: List<String>): AccessibilityNodeInfo? {
        for (label in labels) {
            for (node in root.findAccessibilityNodeInfosByText(label)) {
                if (node.text?.toString()?.trim()?.lowercase() != label) continue
                val target = generateSequence(node) { it.parent }.take(4)
                    .firstOrNull { it.isClickable }
                if (target != null) return target
            }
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
            "almacenamiento y cach\u00e9",
            "almacenamiento y memoria cach\u00e9",
            "almacenamiento",
            "storage & cache",
            "storage",
        )
        private val CLEAR_CACHE = listOf(
            "borrar cach\u00e9",
            "borrar memoria cach\u00e9",
            "borrar la cach\u00e9",
            "vaciar cach\u00e9",
            "eliminar cach\u00e9",
            "clear cache",
        )
    }
}
