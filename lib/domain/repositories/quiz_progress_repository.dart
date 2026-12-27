import '../models/tests_data_model.dart';

/// Keep the installed clients' keys until the catalog migration is verified.
String legacyQuizId(List<Question> questions, String category) {
  final first = questions.isEmpty ? 0 : questions.first.question.hashCode;
  final last = questions.isEmpty ? 0 : questions.last.question.hashCode;
  return '${category}_${first}_${last}_${questions.length}';
}

typedef QuizKey =
    ({String? uid, String category, String quizId, String language});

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
  bool get hasGuestProgress;

  /// Moves guest attempts only after consent. Returns the number of conflicts.
  Future<int> transferGuestProgress(String uid);

  QuizProgress? cached(QuizKey key);

  Set<String> openedQuestions(QuizKey key);
  Future<void> saveOpenedQuestions(QuizKey key, Set<String> ids);

  /// Refresh attempts, including those edited on another device for one account, category and language.
  Future<Map<String, QuizProgress>> refreshAttempts({
    required String uid,
    required String category,
    required String language,
    required Set<String> quizIds,
  });

  /// Returns null for a new attempt and propagates read failures for retry.
  Future<QuizProgress?> readProgress(QuizKey key);

  Future<QuizProgress?> load(QuizKey key);
  Future<void> save(QuizKey key, QuizProgress progress);
  Future<void> clear(QuizKey key, {required bool remote});
}
