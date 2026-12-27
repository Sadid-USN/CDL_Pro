package com.darulasar.cdl_pro

import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
}
