package com.darulasar.cdl_pro

import android.content.Context
import android.media.MediaPlayer
import io.flutter.FlutterInjector
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class InspectionSpeech(private val context: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "cdl_pro/inspection_speech")
    private val main = Handler(Looper.getMainLooper())
    private var speaker: TextToSpeech? = null
    private var recording: MediaPlayer? = null
    private var reply: MethodChannel.Result? = null
    private var ready = false
    private var sequence = 0
    private var speed = 1f
    private var prepared = false
    private var wordStart = 0
    private data class Request(val id: String, val text: String, val locale: Locale, val result: MethodChannel.Result)
    private var pending: Request? = null

    init {
        channel.setMethodCallHandler { call, result ->
            if (call.method == "setSpeed") {
                speed = (call.arguments as Number).toFloat()
                try {
                    changeSpeed()
                    result.success(null)
                } catch (_: Exception) {
                    result.error("audio", "Playback speed unavailable", null)
                }
                return@setMethodCallHandler
            }
            stop()
            if (call.method == "play" || call.method == "speak") {
                speed = call.argument<Number>("speed")?.toFloat() ?: 1f
            }
            when (call.method) {
                "stop" -> result.success(null)
                "play" -> playRecording(call.argument<String>("asset"), result)
                "speak" -> {
                    val text = call.argument<String>("text")
                    val language = call.argument<String>("language")
                    if (text == null || language == null) {
                        result.success(false)
                    } else {
                        pending = Request((++sequence).toString(), text, Locale.forLanguageTag(language), result)
                        if (speaker == null) initialize() else if (ready) play()
                    }
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun changeSpeed() {
        val player = recording
        if (player != null) {
            if (prepared) {
                player.playbackParams = player.playbackParams.setPitch(1f).setSpeed(speed)
            }
            return
        }
        val request = pending ?: return
        if (!ready) return
        // QUEUE_FLUSH restarts synthesis at the last word reported by the engine.
        pending = request.copy(id = (++sequence).toString(), text = request.text.drop(wordStart))
        play()
    }

    private fun playRecording(asset: String?, result: MethodChannel.Result) {
        if (asset == null) {
            result.success(false)
            return
        }
        reply = result
        try {
            val player = MediaPlayer()
            recording = player
            val path = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(asset)
            context.assets.openFd(path).use {
                player.setDataSource(it.fileDescriptor, it.startOffset, it.length)
            }
            player.setOnPreparedListener {
                if (recording === it) {
                    prepared = true
                    runCatching {
                        it.start()
                        if (speed != 1f) changeSpeed()
                    }.onFailure { finishRecording(false) }
                }
            }
            player.setOnCompletionListener { if (recording === it) finishRecording(true) }
            player.setOnErrorListener { active, _, _ ->
                if (recording === active) finishRecording(false)
                true
            }
            player.prepareAsync()
        } catch (_: Exception) {
            finishRecording(false)
        }
    }

    private fun finishRecording(success: Boolean) {
        val player = recording
        recording = null
        prepared = false
        player?.release()
        reply?.success(success)
        reply = null
    }

    private fun initialize() {
        speaker = TextToSpeech(context) { status ->
            main.post {
                val engine = speaker ?: return@post
                if (status != TextToSpeech.SUCCESS) {
                    stop()
                    engine.shutdown()
                    speaker = null
                    return@post
                }
                engine.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
                    override fun onStart(id: String) {}
                    override fun onRangeStart(id: String, start: Int, end: Int, frame: Int) {
                        main.post {
                            if (pending?.id == id && start >= 0) wordStart = start
                        }
                    }
                    override fun onDone(id: String) = finish(id, true)
                    @Deprecated("Required by UtteranceProgressListener")
                    override fun onError(id: String) = finish(id, false)
                    override fun onStop(id: String, interrupted: Boolean) = finish(id, false)
                })
                ready = true
                play()
            }
        }
    }

    private fun play() {
        val request = pending ?: return
        val engine = speaker ?: return
        wordStart = 0
        engine.setSpeechRate(0.9f * speed)
        if (engine.setLanguage(request.locale) < TextToSpeech.LANG_AVAILABLE ||
            engine.speak(request.text, TextToSpeech.QUEUE_FLUSH, null, request.id) == TextToSpeech.ERROR
        ) finish(request.id, false)
    }

    private fun finish(id: String, success: Boolean) {
        main.post {
            if (pending?.id == id) {
                pending?.result?.success(success)
                pending = null
            }
        }
    }

    private fun stop() {
        finishRecording(false)
        pending?.result?.success(false)
        pending = null
        if (ready) speaker?.stop()
    }

    fun close() {
        channel.setMethodCallHandler(null)
        stop()
        speaker?.shutdown()
        speaker = null
    }
}
