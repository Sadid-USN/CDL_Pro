import 'package:cdl_pro/core/utils/quiz_feedback.dart';
import 'package:flutter/foundation.dart';
import 'package:cdl_pro/core/utils/haptic_service.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'Android touch setting is checked for every tap and only one short pulse is sent',
    () async {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var enabled = false;
      final pulses = <MethodCall>[];
      messenger.setMockMethodCallHandler(
        const MethodChannel('cdl_pro/haptics'),
        (call) async => enabled,
      );
      messenger.setMockMethodCallHandler(const MethodChannel('vibration'), (
        call,
      ) async {
        if (call.method == 'vibrate') {
          pulses.add(call);
          return null;
        }
        return true;
      });
      await HapticService.tap();
      expect(pulses, isEmpty);
      enabled = true;
      await HapticService.tap();
      expect(pulses.single.arguments['duration'], lessThan(20));
      enabled = false;
      await HapticService.tap();
      expect(pulses, hasLength(1));
    },
  );

  test(
    'quiz cues use one pulse each with stronger feedback for errors',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final sounds = <String>[];
      final pulses = <MethodCall>[];
      messenger.setMockMethodCallHandler(const MethodChannel('vibration'), (
        call,
      ) async {
        if (call.method == 'vibrate') pulses.add(call);
        return true;
      });
      messenger.setMockMethodCallHandler(
        const MethodChannel('cdl_pro/quiz_audio'),
        (call) async {
          sounds.add(call.arguments as String);
          return null;
        },
      );
      for (final success in [true, false]) {
        QuizFeedback.answer(correct: success);
        await Future<void>.delayed(Duration.zero);
        QuizFeedback.result(passed: success);
        await Future<void>.delayed(Duration.zero);
      }
      expect(sounds, ['correct', 'passed', 'incorrect', 'failed']);
      expect(pulses, hasLength(4));
      for (final key in ['duration', 'amplitude']) {
        expect(pulses[2].arguments[key], greaterThan(pulses[0].arguments[key]));
      }
    },
  );
  test('disabled actions stay disabled', () {
    expect(HapticService.action(null), isNull);
  });
  test(
    'iOS pulse is short and plugin failure does not block the next tap',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      var attempts = 0;
      var actions = 0;
      final pulses = <MethodCall>[];
      messenger.setMockMethodCallHandler(const MethodChannel('vibration'), (
        call,
      ) async {
        if (call.method == 'vibrate') {
          if (attempts++ == 0) throw PlatformException(code: 'unavailable');
          pulses.add(call);
        }
        return true;
      });
      final action = HapticService.action(() => actions++)!;
      action();
      expect(actions, 1);
      await Future<void>.delayed(Duration.zero);
      action();
      await Future<void>.delayed(Duration.zero);
      expect(actions, 2);
      expect(pulses.single.arguments['duration'], lessThan(20));
      expect(pulses.single.arguments['amplitude'], inInclusiveRange(1, 100));
    },
  );
}
