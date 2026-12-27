package com.craftlineinteractive.docscanner

import android.content.Intent
import android.os.StatFs
import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var camera: ScanCamera? = null
    private var files: DeviceFiles? = null

    /** Volume keys take a photo while the scan camera asks for them. */
    override fun dispatchKeyEvent(event: KeyEvent): Boolean {
        val volume = event.keyCode == KeyEvent.KEYCODE_VOLUME_UP ||
            event.keyCode == KeyEvent.KEYCODE_VOLUME_DOWN
        if (volume) {
            val first = event.action == KeyEvent.ACTION_DOWN && event.repeatCount == 0
            if (camera?.onVolumeKey(first) == true) return true
        }
        return super.dispatchKeyEvent(event)
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        camera?.close()
        camera = null
        files?.close()
        files = null
        super.cleanUpFlutterEngine(flutterEngine)
    }

    @Deprecated("The embedding's activity still answers this way")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (files?.onActivityResult(requestCode, resultCode, data) == true) return
        @Suppress("DEPRECATION")
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        camera = ScanCamera(this, this, flutterEngine)
        files = DeviceFiles(this, flutterEngine.dartExecutor.binaryMessenger)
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
