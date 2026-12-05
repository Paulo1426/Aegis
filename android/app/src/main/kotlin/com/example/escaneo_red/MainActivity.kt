package com.example.escaneo_red

import android.app.ActivityManager
import android.app.usage.StorageStatsManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Environment
import android.os.Process
import android.os.StatFs
import android.os.storage.StorageManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.concurrent.thread

// Canal nativo minimo para lo que no expone ningun plugin ya instalado:
// killBackgroundProcesses (permiso normal) y el uso de RAM/almacenamiento.
class MainActivity : FlutterActivity() {
    private val channelName = "aegis/ram"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "killBackgroundProcesses" -> {
                        val pkg = call.argument<String>("package")
                        activityManager().killBackgroundProcesses(pkg)
                        result.success(null)
                    }
                    // En otro hilo: sumar la cache de todas las apps puede tardar.
                    "usage" -> thread {
                        try {
                            val usage = readUsage()
                            runOnUiThread { result.success(usage) }
                        } catch (e: Exception) {
                            runOnUiThread { result.error("usage", e.message, null) }
                        }
                    }
                    "openUsageAccess" -> try {
                        startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("settings", e.message, null)
                    }
                    "autoCleanReady" -> result.success(CacheCleanerService.instance != null)
                    "openAccessibilitySettings" -> try {
                        startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("settings", e.message, null)
                    }
                    "autoClean" -> {
                        val packages = call.argument<List<String>>("packages").orEmpty()
                        thread {
                            val targets = withCache(packages.filter { it != packageName })
                            runOnUiThread {
                                val service = CacheCleanerService.instance
                                if (service == null) {
                                    result.error("accessibility", "Servicio desactivado", null)
                                } else {
                                    if (targets.isNotEmpty()) service.start(targets)
                                    result.success(targets.size)
                                }
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun activityManager() =
        getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager

    // Con "Acceso a datos de uso" visita solo las apps con mas de 1 MB de cache,
    // de mayor a menor; sin el, las visita todas.
    private fun withCache(packages: List<String>): List<String> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return packages
        val stats = getSystemService(StorageStatsManager::class.java)
        return try {
            packages.map { pkg ->
                val size = try {
                    stats.queryStatsForPackage(
                        StorageManager.UUID_DEFAULT,
                        pkg,
                        Process.myUserHandle(),
                    ).cacheBytes
                } catch (e: PackageManager.NameNotFoundException) {
                    0L
                }
                pkg to size
            }.filter { it.second > 1_000_000 }.sortedByDescending { it.second }.map { it.first }
        } catch (e: Exception) {
            packages
        }
    }

    private fun readUsage(): Map<String, Any?> {
        val memory = ActivityManager.MemoryInfo()
        activityManager().getMemoryInfo(memory)
        val disk = StatFs(Environment.getDataDirectory().path)
        var total = disk.totalBytes
        var cache: Long? = null
        val cacheSupported = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val stats = getSystemService(StorageStatsManager::class.java)
            try {
                total = stats.getTotalBytes(StorageManager.UUID_DEFAULT)
            } catch (e: Exception) {
                // Queda el total de la particion de datos.
            }
            try {
                cache = stats.queryStatsForUser(
                    StorageManager.UUID_DEFAULT,
                    Process.myUserHandle(),
                ).cacheBytes
            } catch (e: Exception) {
                // Sin "Acceso a datos de uso" lanza SecurityException: cache = null.
            }
        }
        return mapOf(
            "ramTotal" to memory.totalMem,
            "ramAvailable" to memory.availMem,
            "storageTotal" to total,
            "storageFree" to disk.availableBytes,
            "cache" to cache,
            "cacheSupported" to cacheSupported,
        )
    }
}
