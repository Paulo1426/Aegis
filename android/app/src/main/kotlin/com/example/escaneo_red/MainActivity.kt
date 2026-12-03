package com.example.escaneo_red

import android.app.ActivityManager
import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

// killBackgroundProcesses es API publica, permiso normal (KILL_BACKGROUND_PROCESSES,
// se otorga solo al instalar, sin dialogo): no existe plugin de Flutter que la
// exponga, por eso un canal nativo minimo en vez de agregar una dependencia
// para una sola llamada.
class MainActivity : FlutterActivity() {
    private val channelName = "aegis/ram"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                if (call.method == "killBackgroundProcesses") {
                    val pkg = call.argument<String>("package")
                    val am = getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
                    am.killBackgroundProcesses(pkg)
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
    }
}
