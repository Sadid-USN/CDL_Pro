abstract final class QuizCollections {
  static const english = 'CDLTests';
  static const russian = 'CDLTestsRu';
  static const ukrainian = 'CDLTestsUk';
  static const spanish = 'CDLTestsEs';

  static String forLanguage(String code) => switch (code) {
    'ru' => russian,
    'uk' => ukrainian,
    'es' => spanish,
    _ => english,
  };
}
