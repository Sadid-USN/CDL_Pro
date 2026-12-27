package com.darulasar.cdl_pro

import android.content.res.AssetManager
import android.media.AudioAttributes
import android.media.SoundPool
import io.flutter.FlutterInjector
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

internal class QuizAudio(assets: AssetManager, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "cdl_pro/quiz_audio")
    private val pool = SoundPool.Builder()
        .setMaxStreams(1)
        .setAudioAttributes(
            AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_MEDIA)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
        ).build()
    private val samples = mutableMapOf<String, Int>()
    private val loading = mutableSetOf<Int>()
    private var pending: Pair<Int, MethodChannel.Result>? = null

    init {
        // The channel and load callbacks both run on the main thread.
        pool.setOnLoadCompleteListener { _, id, status ->
            if (!loading.remove(id)) return@setOnLoadCompleteListener
            if (status != 0) samples.values.remove(id)
            val waiting = pending ?: return@setOnLoadCompleteListener
            if (waiting.first == id) {
                pending = null
                if (status == 0) play(id, waiting.second) else unavailable(waiting.second)
            }
        }
        val loader = FlutterInjector.instance().flutterLoader()
        for (cue in listOf("correct", "incorrect", "passed", "failed")) {
            val path = loader.getLookupKeyForAsset("assets/audio/$cue.wav")
            val id = runCatching { assets.openFd(path).use { pool.load(it, 1) } }.getOrNull()
            if (id != null && id > 0) {
                samples[cue] = id
                loading.add(id)
            }
        }
        channel.setMethodCallHandler { call, result ->
            if (call.method != "play") {
                result.notImplemented()
                return@setMethodCallHandler
            }
            // Never play a stale cue after a more recent answer.
            pending?.second?.success(null)
            pending = null
            val id = samples[call.arguments as? String]
            when {
                id == null -> unavailable(result)
                id in loading -> pending = id to result
                else -> play(id, result)
            }
        }
    }

    private fun play(id: Int, result: MethodChannel.Result) {
        if (pool.play(id, 1f, 1f, 1, 0, 1f) == 0) unavailable(result)
        else result.success(null)
    }

    private fun unavailable(result: MethodChannel.Result) {
        result.error("audio", "Quiz sound unavailable", null)
    }

    fun close() {
        channel.setMethodCallHandler(null)
        pool.setOnLoadCompleteListener(null)
        loading.clear()
        pending?.second?.success(null)
        pending = null
        pool.release()
    }
}
