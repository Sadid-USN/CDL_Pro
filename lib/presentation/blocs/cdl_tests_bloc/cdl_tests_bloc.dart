import 'package:cdl_pro/core/utils/user_holder.dart';
import 'package:cdl_pro/domain/models/quiz_score.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'cdl_tests_event.dart';
import 'cdl_tests_state.dart';
import 'quiz_timer.dart';

class CDLTestsBloc extends Bloc<AbstractCDLTestsEvent, AbstractCDLTestsState> {
  CDLTestsBloc(this._progress, this._userHolder) : super(CDLTestsInitial()) {
    on<LoadQuizEvent>(_onLoadQuiz);
    on<AnswerQuestionEvent>(_onAnswerQuestion);
    on<NextQuestionsEvent>(_onNextQuestions);
    on<PreviousQuestionsEvent>(_onPreviousQuestions);
    on<SaveQuizProgressEvent>((_, __) => _save());
    on<LoadQuizProgressEvent>(_onLoadQuizProgress);
    on<ResetQuizEvent>(_onResetQuiz);
    on<StartTimerEvent>((_, __) => _timer.start());
    on<StopTimerEvent>((_, __) => _timer.stop());
  }

  final QuizProgressRepository _progress;
  final UserHolder _userHolder;
  final _timer = QuizTimer();
  QuizKey? _attempt;
  int _generation = 0;
  QuizKey? _skipRestore;

  String? get uid => _userHolder.uid;
  Stream<Duration> get timerStream => _timer.stream;
  Duration get elapsed => _timer.elapsed;
  QuizLoadedState? get _loaded => switch (state) {
    QuizLoadedState loaded => loaded,
    _ => null,
  };
  int get currentPage => _loaded?.currentPage ?? 0;

  String generateQuizIdForQuestions(
    List<Question> questions,
    String subcategory,
  ) => legacyQuizId(questions, subcategory);

  Map<String, dynamic> calculateResults() =>
      (_loaded?.score ?? QuizScore(const [], const {})).toMap();

  QuizScore? cachedScore(
    List<Question> questions,
    String category,
    String language,
  ) {
    final user = uid;
    if (user == null) return null;
    final cached = _progress.cached((
      uid: user,
      category: category,
      quizId: legacyQuizId(questions, category),
      language: language,
    ));
    return cached == null ? null : QuizScore(questions, cached.answers);
  }

  Future<void> _onLoadQuiz(
    LoadQuizEvent event,
    Emitter<AbstractCDLTestsState> emit,
  ) async {
    if (event.questions.isEmpty) return;
    final generation = ++_generation;
    final questions = List<Question>.unmodifiable(event.questions);
    final id = legacyQuizId(questions, event.subcategory);
    final user = uid;
    final key =
        user == null
            ? null
            : (
              uid: user,
              category: event.subcategory,
              quizId: id,
              language: event.initialLanguage,
            );
    _attempt = key;
    final skip = _skipRestore == key;
    _skipRestore = null;
    emit(QuizProgressLoading());
    _timer.restart();
    final saved = key == null || skip ? null : await _progress.load(key);
    if (generation != _generation || emit.isDone) return;
    final initial = QuizLoadedState(
      allQuestions: questions,
      userAnswers: const {},
      currentPage: 0,
      quizCompleted: false,
    );
    final restored = _restore(initial, user == uid ? saved : null);
    final selected = questions.indexWhere(
      (q) => q.id == event.initialQuestionId,
    );
    emit(selected < 0 ? restored : restored.copyWith(currentPage: selected));
  }

  QuizLoadedState _restore(QuizLoadedState current, QuizProgress? progress) {
    if (progress == null) return current;
    _timer.restore(progress.elapsed);
    final page = progress.page;
    return current.copyWith(
      currentPage: page >= 0 && page < current.allQuestions.length ? page : 0,
      userAnswers: progress.answers,
    );
  }

  Future<void> _onLoadQuizProgress(
    LoadQuizProgressEvent event,
    Emitter<AbstractCDLTestsState> emit,
  ) async {
    final key = _attempt;
    final current = _loaded;
    if (key == null ||
        current == null ||
        key.uid != uid ||
        key.quizId != event.quizId ||
        key.category != event.subcategory) {
      return;
    }
    final generation = _generation;
    final saved = await _progress.load(key);
    if (emit.isDone ||
        generation != _generation ||
        key.uid != uid ||
        !identical(current, state)) {
      return;
    }
    emit(_restore(current, saved));
  }

  Future<void> _onAnswerQuestion(
    AnswerQuestionEvent event,
    Emitter<AbstractCDLTestsState> emit,
  ) async {
    final current = _loaded;
    if (current == null || current.userAnswers.containsKey(event.questionId)) {
      return;
    }
    final question = current.allQuestions[current.currentPage];
    if (question.question != event.questionId ||
        !question.options.containsKey(event.selectedOption)) {
      return;
    }
    emit(
      current.copyWith(
        userAnswers: Map.unmodifiable({
          ...current.userAnswers,
          event.questionId: event.selectedOption,
        }),
        quizCompleted: false,
      ),
    );
    await _save();
  }

  Future<void> _onPreviousQuestions(
    PreviousQuestionsEvent event,
    Emitter<AbstractCDLTestsState> emit,
  ) async {
    final current = _loaded;
    if (current == null || current.currentPage == 0) return;
    emit(current.copyWith(currentPage: current.currentPage - 1));
    await _save();
  }

  Future<void> _onNextQuestions(
    NextQuestionsEvent event,
    Emitter<AbstractCDLTestsState> emit,
  ) async {
    final current = _loaded;
    if (current == null) return;
    final next = current.currentPage + 1;
    if (next < current.allQuestions.length) {
      emit(current.copyWith(currentPage: next));
      await _save();
      return;
    }
    final skipped = current.firstSkipped;
    if (skipped >= 0 && skipped < current.currentPage) {
      emit(current.copyWith(currentPage: skipped));
      await _save();
      return;
    }
    final key = _attempt;
    emit(current.copyWith(quizCompleted: true));
    if (key != null && key.uid == uid) {
      await _progress.clear(key, remote: false);
    }
  }

  Future<void> _save() async {
    final key = _attempt;
    final current = _loaded;
    if (key == null ||
        key.uid != uid ||
        current == null ||
        current.quizCompleted) {
      return;
    }
    _skipRestore = null;
    await _progress.save(
      key,
      QuizProgress(
        page: current.currentPage,
        answers: current.userAnswers,
        elapsed: _timer.elapsed,
        language: key.language,
      ),
    );
  }

  Future<void> _onResetQuiz(
    ResetQuizEvent event,
    Emitter<AbstractCDLTestsState> emit,
  ) async {
    final key = _attempt;
    _generation++;
    _skipRestore = key;
    _timer.restart();
    final current = _loaded;
    if (current == null) {
      emit(CDLTestsInitial());
    } else {
      emit(
        current.copyWith(
          currentPage: 0,
          userAnswers: const {},
          quizCompleted: true,
        ),
      );
    }
    if (key != null && key.uid == uid) await _progress.clear(key, remote: true);
  }

  @override
  Future<void> close() async {
    _generation++;
    _timer.stop();
    await super.close();
    await _timer.close();
  }
}
