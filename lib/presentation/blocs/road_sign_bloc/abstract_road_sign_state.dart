import 'package:cdl_pro/domain/models/models.dart';
import 'package:equatable/equatable.dart';

class RoadSignState extends Equatable {
  final List<RoadSignModel> signs;
  final Map<String, Map<String, String>> userAnswers;
  final int currentIndex;
  final bool isQuizMode;
  final String? pending;
  final bool completed;
  int answered(String lang) =>
      signs.where((s) => userAnswers[s.id]?[lang] != null).length;
  int correct(String lang) =>
      signs.where((s) {
        final answer = s.displayLetter(userAnswers[s.id]?[lang]);
        return answer != null && answer == s.quiz[lang]?.correctAnswer;
      }).length;

  const RoadSignState({
    this.signs = const [],
    this.userAnswers = const {},
    this.currentIndex = 0,
    this.isQuizMode = false,
    this.pending,
    this.completed = false,
  });

  @override
  List<Object?> get props => [
    signs,
    userAnswers,
    currentIndex,
    isQuizMode,
    pending,
    completed,
  ];

  RoadSignState copyWith({
    List<RoadSignModel>? signs,
    Map<String, Map<String, String>>? userAnswers,
    int? currentIndex,
    bool? isQuizMode,
    String? pending,
    bool completed = false,
  }) {
    return RoadSignState(
      signs: signs ?? this.signs,
      pending: pending,
      completed: completed,
      userAnswers: userAnswers ?? this.userAnswers,
      currentIndex: currentIndex ?? this.currentIndex,
      isQuizMode: isQuizMode ?? this.isQuizMode,
    );
  }
}
