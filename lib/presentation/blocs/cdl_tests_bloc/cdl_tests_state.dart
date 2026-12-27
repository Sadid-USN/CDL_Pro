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

enum QuizView { practice, result, review }

class QuizLoadedState extends AbstractCDLTestsState {
  final List<Question> allQuestions;
  final Map<String, String> userAnswers;
  final int currentPage;
  final String? pendingOption;
  Question get question => allQuestions[currentPage];
  String? get confirmedOption => userAnswers[question.question];
  final QuizView view;
  final int mistakeIndex;
  final bool mistakePractice;
  final int restartCount;
  bool get quizCompleted => view != QuizView.practice;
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
    this.view = QuizView.practice,
    this.mistakeIndex = 0,
    this.mistakePractice = false,
    this.restartCount = 0,
    this.pendingOption,
    this.isLoadingProgress = false,
    this.mistakesByCategory = const {},
  });

  QuizLoadedState copyWith({
    List<Question>? allQuestions,
    Map<String, String>? userAnswers,
    int? currentPage,
    String? pendingOption,
    QuizView? view,
    int? mistakeIndex,
    int? restartCount,
    bool? isLoadingProgress,
    Map<String, List<Question>>? mistakesByCategory,
  }) {
    return QuizLoadedState(
      allQuestions: allQuestions ?? this.allQuestions,
      userAnswers: userAnswers ?? this.userAnswers,
      currentPage: currentPage ?? this.currentPage,
      pendingOption:
          currentPage != null || userAnswers != null
              ? null
              : pendingOption ?? this.pendingOption,
      view: view ?? this.view,
      mistakeIndex: mistakeIndex ?? this.mistakeIndex,
      mistakePractice: mistakePractice,
      restartCount: restartCount ?? this.restartCount,
      isLoadingProgress: isLoadingProgress ?? this.isLoadingProgress,
      mistakesByCategory: mistakesByCategory ?? this.mistakesByCategory,
    );
  }

  @override
  List<Object?> get props => [
    allQuestions,
    userAnswers,
    currentPage,
    pendingOption,
    view,
    mistakeIndex,
    mistakePractice,
    restartCount,
    isLoadingProgress,
    mistakesByCategory,
  ];
}

class QuizProgressLoading extends AbstractCDLTestsState {}
