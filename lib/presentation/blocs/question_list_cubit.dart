import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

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
  QuestionsReady(this.total, Set<String> ids, this.nextIndex)
    : answered = Set.unmodifiable(ids);
  final int total;
  final Set<String> answered;
  final int? nextIndex;
  int get remaining => total - answered.length;
  double get fraction => total == 0 ? 0 : answered.length / total;
  int get percent => (fraction * 100).round();
}

class QuestionListCubit extends Cubit<QuestionListState> {
  QuestionListCubit(this.block, this.load) : super(const QuestionsLoading()) {
    refresh();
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
      final questions = block.questions;
      final answers = saved?.answers ?? const <String, String>{};
      // Installed versions store answers by prompt. Only use unambiguous matches.
      final prompts = <String, int>{};
      for (final q in questions) {
        prompts[q.question] = (prompts[q.question] ?? 0) + 1;
      }
      final answered = {
        for (final q in questions)
          if (prompts[q.question] == 1 &&
              q.options.containsKey(answers[q.question]))
            q.id,
      };
      final next = questions.indexWhere((q) => !answered.contains(q.id));
      emit(QuestionsReady(questions.length, answered, next < 0 ? null : next));
    } catch (error) {
      if (isClosed || request != _request) return;
      reportFailure('Load question list progress', error);
      emit(const QuestionsFailed());
    }
  }
}
