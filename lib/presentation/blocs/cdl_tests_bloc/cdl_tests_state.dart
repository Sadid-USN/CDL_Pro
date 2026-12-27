import 'package:cdl_pro/domain/models/quiz_score.dart';
import 'package:cdl_pro/domain/models/models.dart';
import 'package:equatable/equatable.dart';

abstract class AbstractCDLTestsState extends Equatable {
  const AbstractCDLTestsState();

  @override
  List<Object?> get props => [];
}

class CDLTestsInitial extends AbstractCDLTestsState {}

class QuizInitialState extends AbstractCDLTestsState {
  const QuizInitialState();

  @override
  List<Object?> get props => [];
}

class QuizLoadedState extends AbstractCDLTestsState {
  final List<Question> allQuestions;
  final Map<String, String> userAnswers;
  final int currentPage;
  final bool quizCompleted;
  final bool isLoadingProgress;

  int get firstSkipped =>
      allQuestions.indexWhere((q) => !userAnswers.containsKey(q.question));
  bool get canFinish =>
      currentPage == allQuestions.length - 1 && firstSkipped < 0;

  QuizScore get score => QuizScore(allQuestions, userAnswers);
  final Map<String, List<Question>> mistakesByCategory;

  const QuizLoadedState({
    required this.allQuestions,
    required this.userAnswers,
    required this.currentPage,
    required this.quizCompleted,
    this.isLoadingProgress = false,
    this.mistakesByCategory = const {},
  });

  QuizLoadedState copyWith({
    List<Question>? allQuestions,
    Map<String, String>? userAnswers,
    int? currentPage,
    bool? quizCompleted,
    bool? isLoadingProgress,
    Map<String, List<Question>>? mistakesByCategory,
  }) {
    return QuizLoadedState(
      allQuestions: allQuestions ?? this.allQuestions,
      userAnswers: userAnswers ?? this.userAnswers,
      currentPage: currentPage ?? this.currentPage,
      quizCompleted: quizCompleted ?? this.quizCompleted,
      isLoadingProgress: isLoadingProgress ?? this.isLoadingProgress,
      mistakesByCategory: mistakesByCategory ?? this.mistakesByCategory,
    );
  }

  @override
  List<Object?> get props => [
    allQuestions,
    userAnswers,
    currentPage,
    quizCompleted,
    isLoadingProgress,
    mistakesByCategory,
  ];
}

class QuizProgressLoading extends AbstractCDLTestsState {}
