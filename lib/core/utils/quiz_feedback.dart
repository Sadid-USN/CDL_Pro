import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'diagnostics.dart';
import 'haptic_service.dart';

enum _Cue { correct, incorrect, passed, failed }

abstract final class QuizFeedback {
  static const _channel = MethodChannel('cdl_pro/quiz_audio');

  static void answer({required bool correct}) =>
      _play(correct ? _Cue.correct : _Cue.incorrect);

  static void result({required bool passed}) =>
      _play(passed ? _Cue.passed : _Cue.failed);

  static void _play(_Cue cue) {
    unawaited(
      HapticService.tap(error: cue == _Cue.incorrect || cue == _Cue.failed),
    );
    if (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.android)) {
      unawaited(_sound(cue));
    }
  }

  static Future<void> _sound(_Cue cue) async {
    try {
      await _channel.invokeMethod<void>('play', cue.name);
    } catch (error) {
      reportFailure('Quiz sound', error);
    }
  }
}
