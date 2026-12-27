import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/progress_preview.dart';

Question fixture(String id, String prompt, {String correct = 'A'}) => Question(
  id: id,
  question: prompt,
  options: const {'A': 'one', 'B': 'two'},
  correctOption: correct,
  description: 'fixture',
);

void main() {
  test('stable ID survives a prompt edit and reordering', () {
    final result = previewProgress(
      original: [fixture('1', 'first'), fixture('2', 'second')],
      revised: [fixture('2', 'updated'), fixture('1', 'first')],
      answersByPrompt: {'second': 'B'},
    );
    expect(result.answersById, {'2': 'B'});
    expect(result.unresolved, 0);
  });
  test('ambiguous and changed records are never assigned automatically', () {
    final source = [
      fixture('1', 'same'),
      fixture('2', 'same'),
      fixture('3', 'changed'),
      fixture('4', 'missing'),
    ];
    final result = previewProgress(
      original: source,
      revised: [...source.take(2), fixture('3', 'changed', correct: 'B')],
      answersByPrompt: {
        'same': 'A',
        'changed': 'B',
        'missing': 'A',
        'unknown': 'B',
      },
    );
    expect(result.answersById, isEmpty);
    expect(result.unresolved, 4);
  });
}
