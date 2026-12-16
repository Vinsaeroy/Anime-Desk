package com.nimora.nimora

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "nimora/crash")
            .setMethodCallHandler { call, result ->
                if (call.method == "takeLastCrash") {
                    val f = File(filesDir, NimoraApplication.CRASH_FILE)
                    val text = if (f.exists()) f.readText() else null
                    f.delete()
                    result.success(text)
                } else {
                    result.notImplemented()
                }
            }
    }
}
