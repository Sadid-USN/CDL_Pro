import 'package:cdl_pro/core/utils/quiz_feedback.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Android feedback calls play once for each matching PCM asset', (
    tester,
  ) async {
    final cues = <String>[];
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('cdl_pro/quiz_audio'),
      (call) async {
        expect(call.method, 'play');
        cues.add(call.arguments as String);
        return null;
      },
    );
    QuizFeedback.answer(correct: true);
    QuizFeedback.answer(correct: false);
    QuizFeedback.result(passed: true);
    QuizFeedback.result(passed: false);
    await tester.pump();
    expect(cues, ['correct', 'incorrect', 'passed', 'failed']);
    for (final cue in cues) {
      final sound = await rootBundle.load('assets/audio/$cue.wav');
      expect(sound.getUint32(0), 0x52494646);
      expect(sound.getUint32(8), 0x57415645);
      expect(sound.lengthInBytes, inInclusiveRange(45, 1024 * 1024));
    }
  });
}
