import 'tests_data_model.dart';

class QuizBlock {
  const QuizBlock._(
    this.number,
    this.start,
    this.questions,
    this.requiresPremium,
  );

  final int? number;
  final int start;
  final List<Question> questions;
  final bool requiresPremium;
  String get range => '$start–${start + questions.length - 1}';

  // Preserve installed clients' boundaries: the first and last prompts
  // participate in legacyQuizId. The full quiz is a separate attempt.
  static List<QuizBlock> forChapter(TestChapter chapter) {
    final questions = chapter.questions.values.toList(growable: false);
    if (questions.isEmpty) return const [];
    final size = chapter.freeLimit > 0 ? chapter.freeLimit : questions.length;
    return [
      for (int i = 0; i < questions.length; i += size)
        QuizBlock._(
          i ~/ size + 1,
          i + 1,
          questions.sublist(i, (i + size).clamp(0, questions.length)),
          i >= chapter.freeLimit,
        ),
      QuizBlock._(null, 1, questions, true),
    ];
  }
}
