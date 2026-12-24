package com.mpdevelop.pump_arena

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Durante o treino ninguém toca na tela, então ela não pode apagar.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "pump_arena/screen")
            .setMethodCallHandler { call, result ->
                if (call.method == "keepOn") {
                    if (call.arguments == true) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                    result.success(null)
                } else if (call.method == "rotation") {
                    // Quartos de volta da tela, de 0 a 3.
                    @Suppress("DEPRECATION")
                    val screen = windowManager.defaultDisplay
                    result.success(screen.rotation)
                } else {
                    result.notImplemented()
                }
            }
    }
}
