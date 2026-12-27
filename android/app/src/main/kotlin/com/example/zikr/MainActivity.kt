package com.example.zikr

import android.view.KeyEvent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val VOLUME_CHANNEL = "com.example.zikr/volume_counter"
    }

    private var volumeChannel: MethodChannel? = null
    private var volumeCountingActive: Boolean = false
    private var countOnVolumeDown: Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        volumeChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            VOLUME_CHANNEL,
        ).apply {
            setMethodCallHandler { call, result ->
                if (call.method == "setConfig") {
                    volumeCountingActive = call.argument<Boolean>("active") ?: false
                    countOnVolumeDown = call.argument<Boolean>("countDown") ?: false
                    result.success(null)
                } else {
                    result.notImplemented()
                }
            }
        }
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (volumeCountingActive && event != null && event.repeatCount == 0) {
            when (keyCode) {
                KeyEvent.KEYCODE_VOLUME_UP -> {
                    volumeChannel?.invokeMethod("onVolumeButton", "up")
                    return true
                }
                KeyEvent.KEYCODE_VOLUME_DOWN -> {
                    if (countOnVolumeDown) {
                        volumeChannel?.invokeMethod("onVolumeButton", "down")
                        return true
                    }
                }
            }
        }
        return super.onKeyDown(keyCode, event)
    }

    override fun onKeyUp(keyCode: Int, event: KeyEvent?): Boolean {
        if (volumeCountingActive) {
            if (keyCode == KeyEvent.KEYCODE_VOLUME_UP ||
                (keyCode == KeyEvent.KEYCODE_VOLUME_DOWN && countOnVolumeDown)
            ) {
                return true
            }
        }
        return super.onKeyUp(keyCode, event)
    }

    override fun onPause() {
        volumeCountingActive = false
        super.onPause()
    }
}
