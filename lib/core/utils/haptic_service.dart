import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:vibration/vibration.dart';

abstract final class HapticService {
  static const _channel = MethodChannel('cdl_pro/haptics');
  static const _androidPulse = (duration: 12, amplitude: 36);
  static const _iosError = (duration: 55, amplitude: 155);
  static const _androidError = (duration: 42, amplitude: 112);
  static const _iosPulse = (duration: 18, amplitude: 88);

  /// Wrap the leaf control only. A disabled control must keep its null handler.
  static VoidCallback? action(VoidCallback? callback) {
    if (callback == null) return null;
    return () {
      unawaited(tap());
      callback();
    };
  }

  static bool? _supported;
  static bool? _amplitudeControl;

  static Future<bool> _canPulse() async =>
      await Vibration.hasVibrator() &&
      await Vibration.hasCustomVibrationsSupport();

  static Future<void> tap({bool error = false}) async {
    try {
      final platform = defaultTargetPlatform;
      if (platform != TargetPlatform.android &&
          platform != TargetPlatform.iOS) {
        return;
      }
      if (!(_supported ??= await _canPulse())) return;
      if (platform == TargetPlatform.android &&
          await _channel.invokeMethod<bool>('touchFeedbackEnabled') != true) {
        return;
      }
      final adjustable =
          _amplitudeControl ??= await Vibration.hasAmplitudeControl();
      final pulse = switch ((platform, error)) {
        (TargetPlatform.iOS, true) => _iosError,
        (TargetPlatform.iOS, false) => _iosPulse,
        (_, true) => _androidError,
        (_, false) => _androidPulse,
      };
      await Vibration.vibrate(
        duration: pulse.duration,
        amplitude: adjustable ? pulse.amplitude : -1,
      );
    } catch (error) {
      _supported = null;
      _amplitudeControl = null;
      reportFailure('Tap feedback', error);
    }
  }
}
