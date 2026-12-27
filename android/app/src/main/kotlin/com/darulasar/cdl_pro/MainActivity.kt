package com.darulasar.cdl_pro

import android.media.AudioManager
import android.provider.Settings
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.install.model.UpdateAvailability
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var speech: InspectionSpeech? = null
    private var audio: QuizAudio? = null
    private var updates: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        volumeControlStream = AudioManager.STREAM_MUSIC
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        audio = QuizAudio(assets, messenger)
        updates = MethodChannel(messenger, "cdl_pro/play_updates")
        updates?.setMethodCallHandler { call, result ->
            if (call.method != "availableVersionCode") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            AppUpdateManagerFactory.create(applicationContext).appUpdateInfo
                .addOnSuccessListener { info ->
                    result.success(
                        if (info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE)
                            info.availableVersionCode() else null
                    )
                }
                .addOnFailureListener { result.error("play_unavailable", "Update check failed", null) }
        }
        speech = InspectionSpeech(applicationContext, flutterEngine.dartExecutor.binaryMessenger)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "cdl_pro/haptics")
            .setMethodCallHandler { call, result ->
                if (call.method == "touchFeedbackEnabled") {
                    val enabled = Settings.System.getInt(
                        contentResolver, Settings.System.HAPTIC_FEEDBACK_ENABLED, 1
                    )
                    result.success(enabled != 0 && window.decorView.isHapticFeedbackEnabled)
                } else {
                    result.notImplemented()
                }
            }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        speech?.close()
        speech = null
        updates?.setMethodCallHandler(null)
        updates = null
        audio?.close()
        audio = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
