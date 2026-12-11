package com.example.escaneo_red

import android.app.ActivityManager
import android.app.AppOpsManager
import android.app.usage.StorageStats
import android.app.usage.StorageStatsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.Environment
import android.os.Process
import android.os.StatFs
import android.os.storage.StorageManager
import android.provider.MediaStore
import android.provider.MediaStore.Files.FileColumns
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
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
                    // Nombre que el propio teléfono anuncia en la red (el mismo
                    // que se ve al emparejar Bluetooth o Wi-Fi Direct).
                    "deviceName" -> result.success(
                        Settings.Global.getString(contentResolver, Settings.Global.DEVICE_NAME)
                            ?: Build.MODEL,
                    )
                    // En otro hilo: sumar la cache de todas las apps puede tardar.
                    "usage" -> background(result) { readUsage() }
                    "storage" -> background(result) {
                        readUsage() + ("breakdown" to readBreakdown())
                    }
                    "appCaches" -> {
                        val packages = call.argument<List<String>>("packages").orEmpty()
                        background(result) {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && hasUsageAccess()) {
                                cacheSizes(packages.filter { it != packageName })
                            } else {
                                null
                            }
                        }
                    }
                    "usageEvents" -> {
                        val since = call.argument<Long>("since")!!
                        background(result) { readUsageEvents(since) }
                    }
                    "openUsageAccess" -> try {
                        startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("settings", e.message, null)
                    }
                    "openBatterySaver" -> try {
                        startActivity(Intent(Settings.ACTION_BATTERY_SAVER_SETTINGS))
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
                                    if (targets.isNotEmpty()) service.start(targets, false)
                                    result.success(targets.size)
                                }
                            }
                        }
                    }
                    "runningApps" -> {
                        val packages = call.argument<List<String>>("packages").orEmpty()
                        background(result) { stoppable(packages) }
                    }
                    "forceStop" -> {
                        val packages = call.argument<List<String>>("packages").orEmpty()
                        val service = CacheCleanerService.instance
                        if (service == null) {
                            result.error("accessibility", "Servicio desactivado", null)
                        } else {
                            val targets = stoppable(packages)
                            if (targets.isNotEmpty()) service.start(targets, true)
                            result.success(targets.size)
                        }
                    }
                    "appSizes" -> {
                        val packages = call.argument<List<String>>("packages").orEmpty()
                        background(result) {
                            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && hasUsageAccess()) {
                                appStats(packages) { it.appBytes + it.dataBytes }
                            } else {
                                null
                            }
                        }
                    }
                    // Audio y documentos de otras apps: desde Android 11 piden
                    // "Acceso a todos los archivos".
                    "sharedFiles" -> {
                        val kind = call.argument<String>("kind") ?: "others"
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
                            result.error("unsupported", "Disponible desde Android 11", null)
                        } else {
                            background(result) {
                                if (Environment.isExternalStorageManager()) readFiles(kind) else null
                            }
                        }
                    }
                    "deleteFiles" -> {
                        val ids = call.argument<List<Number>>("ids").orEmpty()
                        val toTrash = call.argument<Boolean>("toTrash") == true
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
                            result.error("unsupported", "Disponible desde Android 11", null)
                        } else {
                            background(result) { deleteFiles(ids.map { it.toLong() }, toTrash) }
                        }
                    }
                    "openFilesAccess" -> try {
                        startActivity(
                            Intent(
                                Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                                Uri.parse("package:$packageName"),
                            ),
                        )
                        result.success(null)
                    } catch (e: Exception) {
                        result.error("settings", e.message, null)
                    }
                    // Pantalla de permisos: solo la primera vez.
                    "isFirstRun" -> result.success(
                        !getPreferences(Context.MODE_PRIVATE).getBoolean("setupDone", false),
                    )
                    "finishSetup" -> {
                        getPreferences(Context.MODE_PRIVATE).edit()
                            .putBoolean("setupDone", true).apply()
                        result.success(null)
                    }
                    "getThemeMode" -> result.success(
                        getPreferences(Context.MODE_PRIVATE).getString("themeMode", "system"),
                    )
                    "setThemeMode" -> {
                        val mode = call.argument<String>("mode") ?: "system"
                        getPreferences(Context.MODE_PRIVATE).edit()
                            .putString("themeMode", mode).apply()
                        result.success(null)
                    }
                    "specialAccess" -> result.success(
                        mapOf(
                            "usage" to hasUsageAccess(),
                            // null: antes de Android 11 ese permiso no existe.
                            "files" to if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                                Environment.isExternalStorageManager()
                            } else {
                                null
                            },
                            // El ajuste, no la instancia: el servicio tarda en conectarse.
                            "accessibility" to (Settings.Secure.getString(
                                contentResolver,
                                Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
                            )?.contains("$packageName/") == true),
                        ),
                    )
                    else -> result.notImplemented()
                }
            }
    }

    // Apps abiertas (no detenidas) que se pueden cerrar sin romper el equipo:
    // fuera la propia, Ajustes, la interfaz, Play Services, teclado e inicio.
    private fun stoppable(packages: List<String>): List<String> {
        val keyboard = Settings.Secure
            .getString(contentResolver, Settings.Secure.DEFAULT_INPUT_METHOD)
            ?.substringBefore('/')
        val launcher = packageManager.resolveActivity(
            Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME),
            PackageManager.MATCH_DEFAULT_ONLY,
        )?.activityInfo?.packageName
        val essential = setOf(
            packageName,
            "com.android.settings",
            "com.android.systemui",
            "com.google.android.gms",
            keyboard,
            launcher,
        )
        return packages.filter { it !in essential && !isStopped(it) }
    }

    private fun background(result: MethodChannel.Result, read: () -> Any?) {
        thread {
            try {
                val value = read()
                runOnUiThread { result.success(value) }
            } catch (e: Exception) {
                runOnUiThread { result.error("native", e.message, null) }
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun hasUsageAccess() =
        getSystemService(AppOpsManager::class.java).checkOpNoThrow(
            AppOpsManager.OPSTR_GET_USAGE_STATS,
            Process.myUid(),
            packageName,
        ) == AppOpsManager.MODE_ALLOWED

    // Bytes por tipo de contenido; null sin "Acceso a datos de uso".
    // StorageStatsManager no separa documentos/comprimidos/otros: con "Acceso
    // a todos los archivos" se suman por MediaStore; sin él, van todos juntos
    // en "documents" como antes (no se puede saber cuánto es cada uno).
    private fun readBreakdown(): Map<String, Long>? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O || !hasUsageAccess()) return null
        val stats = getSystemService(StorageStatsManager::class.java)
        val user = Process.myUserHandle()
        val files = stats.queryExternalStatsForUser(StorageManager.UUID_DEFAULT, user)
        // stats.queryStatsForUser() (el agregado de todas las apps de una vez)
        // da numeros muy inflados en algunos equipos (visto en un Samsung con
        // Android 16: 219 GB cuando dumpsys diskstats marcaba ~21 GB reales);
        // sumar app por app es lo que ya usa "ver tamaño de cada app" y sí
        // coincide con la cifra real de Android.
        val appsTotal = appStats(
            packageManager.getInstalledApplications(0).map { it.packageName },
        ) { it.appBytes + it.dataBytes }.values.sum()
        // Los archivos propios de las apps ya van dentro de "apps".
        val appFiles = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) files.appBytes else 0L
        val rest = files.totalBytes - files.videoBytes - files.imageBytes -
            files.audioBytes - appFiles
        val canSplit = Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
            Environment.isExternalStorageManager()
        return mapOf(
            "apps" to appsTotal,
            "videos" to files.videoBytes,
            "images" to files.imageBytes,
            "audio" to files.audioBytes,
            // El lado Dart no debe mostrar comprimidos/otros en 0 cuando en
            // realidad es que no se pudieron calcular: avisa si se separó.
            "filesSplit" to if (canSplit) 1L else 0L,
            "documents" to if (canSplit) sumBytes(fileSelection("documents")) else rest,
            "compressed" to if (canSplit) sumBytes(fileSelection("compressed")) else 0L,
            "others" to if (canSplit) sumBytes(fileSelection("others")) else 0L,
        )
    }

    // Suma SIZE de las filas de MediaStore.Files que cumplen [selection],
    // ignorando carpetas indexadas (no tienen contenido propio que pese).
    @androidx.annotation.RequiresApi(Build.VERSION_CODES.R)
    private fun sumBytes(selection: String): Long {
        var total = 0L
        contentResolver.query(
            MediaStore.Files.getContentUri("external"),
            arrayOf(FileColumns.SIZE, FileColumns.DATA),
            selection,
            null,
            null,
        )?.use {
            while (it.moveToNext()) {
                val path = it.getString(1) ?: continue
                if (File(path).isFile) total += it.getLong(0)
            }
        }
        return total
    }

    // Entradas y salidas de primer plano desde [since]; null sin permiso.
    private fun readUsageEvents(since: Long): List<List<Any>>? {
        if (!hasUsageAccess()) return null
        val events = getSystemService(UsageStatsManager::class.java)
            .queryEvents(since, System.currentTimeMillis())
        val event = UsageEvents.Event()
        val out = ArrayList<List<Any>>()
        while (events.getNextEvent(event)) {
            // 1 = a primer plano, 2 = sale de el, 26 = apagado del equipo.
            if (event.eventType == 1 || event.eventType == 2 || event.eventType == 26) {
                out.add(
                    listOf<Any>(
                        event.packageName,
                        event.className ?: "",
                        event.eventType,
                        event.timeStamp,
                    ),
                )
            }
        }
        return out
    }

    private fun activityManager() =
        getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager

    // Con "Acceso a datos de uso" visita solo las apps con mas de 1 MB de cache,
    // de mayor a menor; sin el, las visita todas.
    private fun withCache(packages: List<String>): List<String> {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return packages
        return try {
            cacheSizes(packages).filter { it.value > 1_000_000 }.entries
                .sortedByDescending { it.value }.map { it.key }
        } catch (e: Exception) {
            packages
        }
    }

    // Lanza SecurityException sin "Acceso a datos de uso".
    @androidx.annotation.RequiresApi(Build.VERSION_CODES.O)
    private fun cacheSizes(packages: List<String>) = appStats(packages) { it.cacheBytes }

    @androidx.annotation.RequiresApi(Build.VERSION_CODES.O)
    private fun appStats(
        packages: List<String>,
        bytes: (StorageStats) -> Long,
    ): Map<String, Long> {
        val stats = getSystemService(StorageStatsManager::class.java)
        return packages.associateWith { pkg ->
            try {
                bytes(
                    stats.queryStatsForPackage(
                        StorageManager.UUID_DEFAULT,
                        pkg,
                        Process.myUserHandle(),
                    ),
                )
            } catch (e: PackageManager.NameNotFoundException) {
                0L
            }
        }
    }

    // "audio", "documents", "compressed" u "others" (lo que MediaStore no
    // clasifica ni es foto/video/audio/documento, p.ej. instaladores .apk).
    private val archiveExtensions = listOf("zip", "rar", "7z", "tar", "gz", "tgz", "bz2", "xz")

    // MediaStore.Files.FileColumns.MEDIA_TYPE: 1 imagen, 2 audio, 3 video,
    // 6 documento (pdf/doc/xls/txt...). Los comprimidos no tienen tipo propio
    // ahí, así que se detectan por extensión del nombre de archivo.
    private fun fileSelection(kind: String): String {
        val archive = archiveExtensions.joinToString(" OR ") {
            "LOWER(${FileColumns.DATA}) LIKE '%.$it'"
        }
        return when (kind) {
            "audio" -> "${FileColumns.MEDIA_TYPE} = 2"
            "documents" -> "${FileColumns.MEDIA_TYPE} = 6"
            "compressed" -> "${FileColumns.MEDIA_TYPE} NOT IN (1, 2, 3, 6) AND ($archive)"
            else -> "${FileColumns.MEDIA_TYPE} NOT IN (1, 2, 3, 6) AND NOT ($archive)"
        }
    }

    @Suppress("DEPRECATION")
    private fun readFiles(kind: String): List<Map<String, Any>> {
        val out = ArrayList<Map<String, Any>>()
        contentResolver.query(
            MediaStore.Files.getContentUri("external"),
            arrayOf(FileColumns._ID, FileColumns.DATA, FileColumns.SIZE, FileColumns.DATE_MODIFIED),
            fileSelection(kind),
            null,
            "${FileColumns.SIZE} DESC",
        )?.use {
            while (it.moveToNext()) {
                val path = it.getString(1) ?: continue
                // Las carpetas tambien estan indexadas.
                if (!File(path).isFile) continue
                out.add(
                    mapOf(
                        "id" to it.getLong(0),
                        "path" to path,
                        "size" to it.getLong(2),
                        "modified" to it.getLong(3) * 1000,
                    ),
                )
            }
        }
        return out
    }

    // Devuelve cuantos se borraron o fueron a la papelera.
    @androidx.annotation.RequiresApi(Build.VERSION_CODES.R)
    private fun deleteFiles(ids: List<Long>, toTrash: Boolean): Int = ids.count { id ->
        val uri = ContentUris.withAppendedId(MediaStore.Files.getContentUri("external"), id)
        try {
            if (toTrash) {
                val trashed = ContentValues().apply { put(MediaStore.MediaColumns.IS_TRASHED, 1) }
                contentResolver.update(uri, trashed, null, null) > 0
            } else {
                contentResolver.delete(uri, null, null) > 0
            }
        } catch (e: Exception) {
            false
        }
    }

    private fun readUsage(): Map<String, Any?> {
        val memory = ActivityManager.MemoryInfo()
        activityManager().getMemoryInfo(memory)
        val disk = StatFs(Environment.getDataDirectory().path)
        // StorageStatsManager.getTotalBytes() se probó aquí antes, pero en un
        // Samsung con Android 16 devolvía el disco completo (datos + sistema,
        // ~33 GB que el usuario nunca puede usar); el StatFs de la partición
        // de datos coincide con lo que reporta "df" y es lo que el usuario
        // realmente tiene disponible.
        val total = disk.totalBytes
        var cache: Long? = null
        val cacheSupported = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            try {
                // Igual que "apps" en readBreakdown(): el agregado de
                // queryStatsForUser() puede venir inflado, se suma app por app.
                cache = cacheSizes(
                    packageManager.getInstalledApplications(0).map { it.packageName },
                ).values.sum()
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
            "canCloseApps" to (Build.VERSION.SDK_INT < Build.VERSION_CODES.UPSIDE_DOWN_CAKE),
            "battery" to getSystemService(BatteryManager::class.java)
                .getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY),
        )
    }
}
