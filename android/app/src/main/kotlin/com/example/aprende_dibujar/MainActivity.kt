package com.example.aprende_dibujar

import android.os.Handler
import android.os.Looper
import android.os.Process
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.system.exitProcess

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "aprende_dibujar/app",
        ).setMethodCallHandler { call, result ->
            if (call.method == "exitApp") {
                result.success(null)
                finishAndRemoveTask()
                Handler(Looper.getMainLooper()).postDelayed({
                    Process.killProcess(Process.myPid())
                    exitProcess(0)
                }, 150)
            } else {
                result.notImplemented()
            }
        }
    }
}
