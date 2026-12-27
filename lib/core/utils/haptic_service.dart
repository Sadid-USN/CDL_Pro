import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:vibration/vibration.dart';

abstract final class HapticService {
  static const _channel = MethodChannel('cdl_pro/haptics');
  static const _duration = 12;
  static const _amplitude = 36;
  static Future<bool>? _supported;
  static Future<bool>? _amplitudeControl;

  static Future<bool> _canPulse() async =>
      await Vibration.hasVibrator() &&
      await Vibration.hasCustomVibrationsSupport();

  static Future<void> tap() async {
    try {
      if (!await (_supported ??= _canPulse())) return;
      if (defaultTargetPlatform == TargetPlatform.android &&
          await _channel.invokeMethod<bool>('touchFeedbackEnabled') != true) {
        return;
      }
      final adjustable =
          await (_amplitudeControl ??= Vibration.hasAmplitudeControl());
      await Vibration.vibrate(
        duration: _duration,
        amplitude: adjustable ? _amplitude : -1,
      );
    } catch (error) {
      _supported = Future.value(false);
      reportFailure('Tap feedback', error);
    }
  }
}
