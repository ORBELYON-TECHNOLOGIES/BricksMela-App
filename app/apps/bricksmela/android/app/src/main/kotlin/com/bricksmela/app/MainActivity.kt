package com.bricksmela.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.os.Bundle
import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Hosts the Flutter app and implements screen protection (SRS AUTH-11):
 * FLAG_SECURE is set while the revealed-number, leads and checkout screens
 * are open and cleared when they close, so other screens allow screenshots.
 */
class MainActivity : FlutterActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // The channel push notifications arrive on; the manifest names it.
        // Creating it again changes nothing, and what the user set for it in
        // the phone's settings is kept.
        getSystemService(NotificationManager::class.java).createNotificationChannel(
            NotificationChannel(UPDATES_CHANNEL, getString(R.string.updates_channel), NotificationManager.IMPORTANCE_DEFAULT),
        )
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, SECURE_SCREEN_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "enable" -> {
                        window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        result.success(null)
                    }
                    "disable" -> {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private companion object {
        const val SECURE_SCREEN_CHANNEL = "com.bricksmela/secure_screen"
        const val UPDATES_CHANNEL = "updates"
    }
}
