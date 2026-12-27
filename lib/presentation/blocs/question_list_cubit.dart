import 'dart:async';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'cdl_tests_bloc/cdl_tests_state.dart';

sealed class QuestionListState {
  const QuestionListState();
}

class QuestionsLoading extends QuestionListState {
  const QuestionsLoading();
}

class QuestionsFailed extends QuestionListState {
  const QuestionsFailed();
}

class QuestionsReady extends QuestionListState {
  QuestionsReady(
    this.total,
    Map<String, bool> results,
    this.nextIndex, {
    Set<String> opened = const {},
  }) : opened = Set.unmodifiable(opened),
       correctById = Map.unmodifiable(results);
  factory QuestionsReady.fromBlock(
    QuizBlock block,
    QuizProgress? saved, {
    Set<String> opened = const {},
  }) {
    return QuestionsReady.fromAnswers(
      block,
      saved?.answers ?? const {},
      opened: opened,
    );
  }
  factory QuestionsReady.fromAnswers(
    QuizBlock block,
    Map<String, String> answers, {
    required Set<String> opened,
  }) {
    final questions = block.questions;
    // Installed versions store answers by prompt. Only use unambiguous matches.
    final prompts = <String, int>{};
    for (final q in questions) {
      prompts[q.question] = (prompts[q.question] ?? 0) + 1;
    }
    final answered = {
      for (final q in questions)
        if (prompts[q.question] == 1 &&
            q.options.containsKey(answers[q.question]))
          q.id: answers[q.question] == q.correctOption,
    };
    final next = questions.indexWhere((q) => !answered.containsKey(q.id));
    return QuestionsReady(
      questions.length,
      answered,
      next < 0 ? null : next,
      opened: opened,
    );
  }

  final int total;
  final Set<String> opened;
  final Map<String, bool> correctById;
  Iterable<String> get answered => correctById.keys;
  final int? nextIndex;
  int get remaining => total - answered.length;
  double get fraction => total == 0 ? 0 : answered.length / total;
  int get percent => (fraction * 100).round();
}

class QuestionListCubit extends Cubit<QuestionListState> {
  QuestionListCubit(
    this.block,
    this.load, {
    Set<String> opened = const {},
    this.saveOpened,
  }) : _opened = {...opened},
       super(const QuestionsLoading()) {
    refresh();
  }

  factory QuestionListCubit.forAccount(
    QuizBlock block,
    QuizProgressRepository repository,
    QuizKey key,
  ) => QuestionListCubit(
    block,
    () => repository.readProgress(key),
    opened: repository.openedQuestions(key),
    saveOpened: (ids) => repository.saveOpenedQuestions(key, ids),
  );

  final Set<String> _opened;
  final Future<void> Function(Set<String>)? saveOpened;

  int _restartCount = 0;

  // Keep the underlying grid current even when a route is removed directly.
  void onQuizState(AbstractCDLTestsState state) {
    if (state is QuizProgressLoading) _restartCount = 0;
    if (isClosed ||
        state is! QuizLoadedState ||
        state.mistakePractice ||
        state.quizCompleted) {
      return;
    }
    final index = state.currentPage;
    if (index < 0 ||
        index >= block.questions.length ||
        index >= state.allQuestions.length ||
        !identical(state.allQuestions[index], block.questions[index])) {
      return;
    }
    if (state.restartCount != _restartCount) {
      _restartCount = state.restartCount;
      _opened.clear();
    }
    if (_opened.add(block.questions[index].id)) {
      unawaited(saveOpened?.call(Set.unmodifiable(_opened)));
    }
    _request++;
    emit(QuestionsReady.fromAnswers(block, state.userAnswers, opened: _opened));
  }

  final QuizBlock block;
  final Future<QuizProgress?> Function()? load;
  int _request = 0;

  Future<void> refresh() async {
    final request = ++_request;
    if (state is QuestionsFailed) emit(const QuestionsLoading());
    try {
      final saved = load == null ? null : await load!();
      if (isClosed || request != _request) return;
      emit(QuestionsReady.fromBlock(block, saved, opened: _opened));
    } catch (error) {
      if (isClosed || request != _request) return;
      reportFailure('Load question list progress', error);
      emit(const QuestionsFailed());
    }
  }
}
