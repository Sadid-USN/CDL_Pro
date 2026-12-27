import '../models/tests_data_model.dart';

/// Keep the installed clients' keys until the catalog migration is verified.
String legacyQuizId(List<Question> questions, String category) {
  final first = questions.isEmpty ? 0 : questions.first.question.hashCode;
  final last = questions.isEmpty ? 0 : questions.last.question.hashCode;
  return '${category}_${first}_${last}_${questions.length}';
}

typedef QuizKey =
    ({String uid, String category, String quizId, String language});

class QuizProgress {
  QuizProgress({
    required this.page,
    required Map<String, String> answers,
    required this.elapsed,
    required this.language,
  }) : answers = Map.unmodifiable(answers);

  final int page;
  final Map<String, String> answers;
  final Duration elapsed;
  final String language;
}

abstract interface class QuizProgressRepository {
  QuizProgress? cached(QuizKey key);
  Future<QuizProgress?> load(QuizKey key);
  Future<void> save(QuizKey key, QuizProgress progress);
  Future<void> clear(QuizKey key, {required bool remote});
}
