package com.craftlineinteractive.docscanner

import android.content.Intent
import android.os.StatFs
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            STORAGE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            if (call.method == "getFreeBytes") {
                try {
                    val stat = StatFs(filesDir.absolutePath)
                    result.success(stat.availableBytes)
                } catch (e: Exception) {
                    result.error("STORAGE_STAT_FAILED", e.javaClass.simpleName, null)
                }
            } else {
                result.notImplemented()
            }
        }
    }

    private companion object {
        const val STORAGE_CHANNEL = "com.craftlineinteractive.docscanner/storage"
    }
}
