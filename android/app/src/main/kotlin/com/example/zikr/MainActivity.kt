package com.example.zikr

import android.content.ClipData
import android.content.ContentValues
import android.content.Intent
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.view.KeyEvent
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.lang.ref.WeakReference

class MainActivity : FlutterActivity() {
    companion object {
        private const val VOLUME_CHANNEL = "com.example.zikr/volume_counter"
        private const val EXPORT_CHANNEL = "com.example.zikr/report_export"
        private const val HOME_WIDGET_CHANNEL = "com.example.zikr/home_widget"

        private var activeActivityRef: WeakReference<MainActivity>? = null
        private var activeWidgetChannelRef: WeakReference<MethodChannel>? = null

        fun notifyWidgetUpdated() {
            val activity = activeActivityRef?.get() ?: return
            val channel = activeWidgetChannelRef?.get() ?: return
            activity.runOnUiThread {
                channel.invokeMethod("onWidgetUpdated", null)
            }
        }
    }

    private var volumeChannel: MethodChannel? = null
    private var widgetChannel: MethodChannel? = null
    private var volumeCountingActive: Boolean = false
    private var countOnVolumeDown: Boolean = false

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        activeActivityRef = WeakReference(this)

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

        widgetChannel = MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            HOME_WIDGET_CHANNEL,
        ).apply {
            setMethodCallHandler { call, result ->
                when (call.method) {
                    "updateWidgetState" -> {
                        val args = call.arguments as? Map<*, *>
                        if (args == null) {
                            result.error("INVALID_ARGS", "Expected map arguments", null)
                            return@setMethodCallHandler
                        }
                        ZikrHomeWidgetProvider.saveSnapshotFromFlutter(applicationContext, args)
                        result.success(null)
                    }
                    "consumePendingIncrements" -> {
                        val list = ZikrHomeWidgetProvider.consumePendingIncrements(applicationContext)
                        result.success(list)
                    }
                    else -> result.notImplemented()
                }
            }
        }
        activeWidgetChannelRef = WeakReference(widgetChannel)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            EXPORT_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "shareFile" -> {
                    val filename = call.argument<String>("filename")
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    val bytes = call.argument<ByteArray>("bytes")
                    val subject = call.argument<String>("subject")
                    val text = call.argument<String>("text")
                    if (filename.isNullOrBlank() || bytes == null) {
                        result.error("INVALID_ARGS", "Missing filename or bytes", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val safeName = File(filename).name
                        val exportDir = File(cacheDir, "exports").apply { mkdirs() }
                        val target = File(exportDir, safeName)
                        target.writeBytes(bytes)
                        val uri = FileProvider.getUriForFile(
                            this,
                            "$packageName.fileprovider",
                            target,
                        )
                        val sendIntent = Intent(Intent.ACTION_SEND).apply {
                            type = mimeType
                            putExtra(Intent.EXTRA_STREAM, uri)
                            if (!subject.isNullOrBlank()) {
                                putExtra(Intent.EXTRA_SUBJECT, subject)
                            }
                            if (!text.isNullOrBlank()) {
                                putExtra(Intent.EXTRA_TEXT, text)
                            }
                            clipData = ClipData.newUri(contentResolver, safeName, uri)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        startActivity(Intent.createChooser(sendIntent, subject ?: safeName))
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SHARE_ERROR", e.message, null)
                    }
                }
                "saveFile" -> {
                    val filename = call.argument<String>("filename")
                    val mimeType = call.argument<String>("mimeType") ?: "application/octet-stream"
                    val bytes = call.argument<ByteArray>("bytes")
                    if (filename.isNullOrBlank() || bytes == null) {
                        result.error("INVALID_ARGS", "Missing filename or bytes", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val safeName = File(filename).name
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                            val values = ContentValues().apply {
                                put(MediaStore.Downloads.DISPLAY_NAME, safeName)
                                put(MediaStore.Downloads.MIME_TYPE, mimeType)
                                put(
                                    MediaStore.Downloads.RELATIVE_PATH,
                                    "${Environment.DIRECTORY_DOWNLOADS}/Zikr",
                                )
                            }
                            val resolver = contentResolver
                            val uri = resolver.insert(
                                MediaStore.Downloads.EXTERNAL_CONTENT_URI,
                                values,
                            ) ?: throw IllegalStateException("Could not create MediaStore entry")
                            resolver.openOutputStream(uri)?.use { stream ->
                                stream.write(bytes)
                                stream.flush()
                            } ?: throw IllegalStateException("Could not open MediaStore stream")
                            result.success("Downloads/Zikr/$safeName")
                        } else {
                            val dir = getExternalFilesDir(Environment.DIRECTORY_DOCUMENTS)
                                ?: filesDir
                            val outFile = File(dir, safeName)
                            outFile.writeBytes(bytes)
                            result.success(outFile.absolutePath)
                        }
                    } catch (e: Exception) {
                        result.error("SAVE_ERROR", e.message, null)
                    }
                }
                "shareText" -> {
                    val text = call.argument<String>("text")
                    val subject = call.argument<String>("subject")
                    if (text.isNullOrEmpty()) {
                        result.error("INVALID_ARGS", "Missing text", null)
                        return@setMethodCallHandler
                    }
                    try {
                        val sendIntent = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, text)
                            if (!subject.isNullOrBlank()) {
                                putExtra(Intent.EXTRA_SUBJECT, subject)
                            }
                        }
                        startActivity(Intent.createChooser(sendIntent, subject ?: "Zikr"))
                        result.success(true)
                    } catch (e: Exception) {
                        result.error("SHARE_ERROR", e.message, null)
                    }
                }
                else -> result.notImplemented()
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

    override fun onResume() {
        super.onResume()
        if (ZikrHomeWidgetProvider.hasPendingIncrements(applicationContext)) {
            widgetChannel?.invokeMethod("onWidgetUpdated", null)
        }
    }

    override fun onPause() {
        volumeCountingActive = false
        super.onPause()
    }

    override fun onDestroy() {
        if (activeActivityRef?.get() === this) {
            activeActivityRef = null
            activeWidgetChannelRef = null
        }
        super.onDestroy()
    }
}
