import 'tests_data_model.dart';

class QuizScore {
  QuizScore(List<Question> questions, Map<String, String> answers)
    : total = questions.length,
      correct =
          questions.where((q) => answers[q.question] == q.correctOption).length,
      mistakes = List.unmodifiable(
        questions.where((q) {
          final answer = answers[q.question];
          return answer != null && answer != q.correctOption;
        }),
      );

  static const passingPercent = 90;
  final int total;
  final int correct;
  final List<Question> mistakes;
  int get answered => correct + mistakes.length;
  int get wrong => total - correct;
  double get percentage => total == 0 ? 0 : correct / total * 100;
  bool get passed => percentage >= passingPercent;

  Map<String, dynamic> toMap() => {
    'total': total,
    'correct': correct,
    'wrong': wrong,
    'percentage': percentage,
    'passed': passed,
  };
}
