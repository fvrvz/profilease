package com.profilease.practitioner_app

import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.Ringtone
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var activeRingtone: Ringtone? = null
    private var activePlayer: MediaPlayer? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            @Suppress("DEPRECATION")
            val currentDisplay =
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) display else windowManager.defaultDisplay
            currentDisplay?.supportedModes?.maxByOrNull { it.refreshRate }?.let { bestMode ->
                val params = window.attributes
                params.preferredDisplayModeId = bestMode.modeId
                window.attributes = params
            }
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.profilease/sound")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "listNotificationTones" -> {
                        result.success(listDeviceNotificationTones())
                    }
                    "getAppVersion" -> {
                        val version = try {
                            packageManager.getPackageInfo(packageName, 0).versionName ?: "1.7.2"
                        } catch (_: Exception) {
                            "1.7.2"
                        }
                        result.success(version)
                    }
                    "playChime" -> {
                        val tone = call.argument<String>("tone") ?: "native"
                        playNotificationTone(tone)
                        result.success(null)
                    }
                    "isIgnoringBatteryOptimizations" -> {
                        val ignoring = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                            pm.isIgnoringBatteryOptimizations(packageName)
                        } else {
                            true
                        }
                        result.success(ignoring)
                    }
                    "requestIgnoreBatteryOptimizations" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                            try {
                                val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                                if (!pm.isIgnoringBatteryOptimizations(packageName)) {
                                    val intent = Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS).apply {
                                        data = Uri.parse("package:$packageName")
                                    }
                                    startActivity(intent)
                                }
                            } catch (_: Exception) {
                                try {
                                    startActivity(Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS))
                                } catch (_: Exception) {}
                            }
                        }
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun listDeviceNotificationTones(): List<Map<String, String>> {
        val list = mutableListOf<Map<String, String>>()
        try {
            val manager = RingtoneManager(this).apply {
                setType(RingtoneManager.TYPE_NOTIFICATION)
            }
            val cursor = manager.cursor
            while (cursor.moveToNext()) {
                val title = cursor.getString(RingtoneManager.TITLE_COLUMN_INDEX) ?: continue
                val uri = manager.getRingtoneUri(cursor.position)?.toString() ?: continue
                list.add(mapOf("id" to uri, "label" to title, "sublabel" to "Phone notification tone"))
            }
        } catch (_: Exception) {
            // Fallback handled by Dart defaults
        }
        return list
    }

    private fun playNotificationTone(tone: String) {
        if (tone == "silent") return
        stopPlayback()

        if (tone == "chime") {
            try {
                val player = MediaPlayer.create(this, R.raw.appointment_chime)
                if (player != null) {
                    player.setAudioAttributes(
                        AudioAttributes.Builder()
                            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                            .build()
                    )
                    player.setOnCompletionListener { it.release() }
                    player.start()
                    activePlayer = player
                    return
                }
            } catch (_: Exception) {
            }
        }

        try {
            val uri: Uri = when {
                tone.startsWith("content://") || tone.startsWith("file://") -> Uri.parse(tone)
                else -> RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
            }
            val rt = RingtoneManager.getRingtone(applicationContext, uri)
            if (rt != null) {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
                    rt.audioAttributes = AudioAttributes.Builder()
                        .setUsage(AudioAttributes.USAGE_NOTIFICATION)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build()
                }
                rt.play()
                activeRingtone = rt
            }
        } catch (_: Exception) {
        }
    }

    private fun stopPlayback() {
        try {
            activeRingtone?.stop()
        } catch (_: Exception) {
        }
        activeRingtone = null
        try {
            activePlayer?.stop()
            activePlayer?.release()
        } catch (_: Exception) {
        }
        activePlayer = null
    }
}
