package com.darulasar.cdl_pro

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioManager
import android.media.SoundPool
import android.provider.Settings
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var speech: InspectionSpeech? = null
    private var sounds: SoundPool? = null
    private var audioChannel: MethodChannel? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        configureQuizAudio(flutterEngine)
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

    private fun configureQuizAudio(engine: FlutterEngine) {
        val manager = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val pool = SoundPool.Builder()
            .setMaxStreams(1)
            .setAudioAttributes(AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build())
            .build()
        sounds = pool
        val loader = FlutterInjector.instance().flutterLoader()
        val samples = mutableMapOf<String, Int>()
        for (cue in listOf("correct", "incorrect", "passed", "failed")) {
            val path = loader.getLookupKeyForAsset("assets/audio/$cue.wav")
            runCatching { assets.openFd(path).use { pool.load(it, 1) } }
                .onSuccess { samples[cue] = it }
        }
        audioChannel = MethodChannel(engine.dartExecutor.binaryMessenger, "cdl_pro/quiz_audio")
        audioChannel?.setMethodCallHandler { call, result ->
            val sample = samples[call.arguments as? String]
            when {
                call.method != "play" -> result.notImplemented()
                manager.ringerMode != AudioManager.RINGER_MODE_NORMAL -> result.success(null)
                sample == null || pool.play(sample, 1f, 1f, 1, 0, 1f) == 0 ->
                    result.error("audio", "Quiz sound unavailable", null)
                else -> result.success(null)
            }
        }
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        speech?.close()
        speech = null
        audioChannel?.setMethodCallHandler(null)
        audioChannel = null
        sounds?.release()
        sounds = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
