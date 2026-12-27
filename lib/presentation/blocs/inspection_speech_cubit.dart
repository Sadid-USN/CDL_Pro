import 'dart:async';
import 'package:cdl_pro/data/impl/inspection_recordings.dart';
import 'package:cdl_pro/domain/models/pre_trip_inspection_model.dart';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum SpeechStatus { idle, reading, unavailable }

enum InspectionSpeed {
  normal(1),
  slow(0.85),
  slower(0.7),
  slowest(0.5);

  const InspectionSpeed(this.factor);
  final double factor;
  InspectionSpeed get next => values[(index + 1) % values.length];
  String get label => this == normal ? '1×' : '$factor×';
}

typedef InspectionSpeechState =
    ({SpeechStatus status, InspectionSpeed speed, (String, String)? active});

class InspectionSpeechCubit extends Cubit<InspectionSpeechState> {
  InspectionSpeechCubit({
    InspectionRecordings? recordings,
    this.useRecordings = true,
  }) : _recordings = recordings,
       super((
         status: SpeechStatus.idle,
         speed: InspectionSpeed.normal,
         active: null,
       ));
  final bool useRecordings;
  InspectionRecordings? _recordings;
  static const _channel = MethodChannel('cdl_pro/inspection_speech');
  static const _voices = {
    'en': 'en-US',
    'ru': 'ru-RU',
    'uk': 'uk-UA',
    'es': 'es-US',
  };
  static const _units = {
    'en': 'P S I',
    'ru': 'пи эс ай',
    'uk': 'пі ес ай',
    'es': 'pe ese i',
  };
  int _request = 0;
  SpeechStatus statusFor(String text, String language) =>
      state.active == (text, language) ? state.status : SpeechStatus.idle;

  Future<void> cycleSpeed() async {
    final next = state.speed.next;
    emit((speed: next, status: state.status, active: state.active));
    if (state.status != SpeechStatus.reading) return;
    try {
      await _channel.invokeMethod<void>('setSpeed', next.factor);
    } catch (error) {
      reportFailure('Adjust inspection speech speed', error);
    }
  }

  Future<void> toggle(
    String text,
    String language, {
    AirBrakeScene? scene,
    int? chapterId,
  }) async {
    if (state.status == SpeechStatus.reading) {
      final same = state.active == (text, language);
      stop();
      if (same) return;
    }
    final request = ++_request;
    emit((
      status: SpeechStatus.reading,
      speed: state.speed,
      active: (text, language),
    ));
    var completed = false;
    if (useRecordings && (scene != null || chapterId != null)) {
      try {
        final catalog = _recordings ??= await InspectionRecordings.load();
        if (request != _request || isClosed) return;
        final asset = catalog.lookup(
          scene,
          language,
          text,
          chapterId: chapterId,
        );
        if (asset != null) {
          completed = await _play('play', {'asset': asset});
        }
      } catch (error) {
        reportFailure('Play recorded inspection step', error);
      }
    }
    if (!completed && request == _request && !isClosed) {
      try {
        completed = await _play('speak', {
          'language': _voices[language] ?? 'en-US',
          'text': text.replaceAll('PSI', _units[language] ?? 'P S I'),
        });
      } catch (error) {
        reportFailure('Read inspection step', error);
        if (request == _request) unawaited(_silence());
      }
    }
    if (!isClosed && request == _request) {
      emit((
        status: completed ? SpeechStatus.idle : SpeechStatus.unavailable,
        speed: state.speed,
        active: completed ? null : (text, language),
      ));
    }
  }

  Future<bool> _play(String method, Map<String, String> args) async =>
      await _channel
          .invokeMethod<bool>(method, {...args, 'speed': state.speed.factor})
          .timeout(const Duration(minutes: 2)) ==
      true;

  Future<void> _silence() async {
    try {
      await _channel.invokeMethod<void>('stop');
    } catch (error) {
      reportFailure('Stop inspection speech', error);
    }
  }

  void stop() {
    if (isClosed || state.status == SpeechStatus.idle) return;
    _request++;
    if (state.status == SpeechStatus.reading) unawaited(_silence());
    emit((status: SpeechStatus.idle, speed: state.speed, active: null));
  }

  @override
  Future<void> close() {
    stop();
    return super.close();
  }
}
