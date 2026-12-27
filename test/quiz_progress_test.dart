import 'dart:async';

import 'package:cdl_pro/core/constants/quiz_collections.dart';
import 'package:cdl_pro/core/utils/user_holder.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:flutter_test/flutter_test.dart';

class _Progress extends Fake implements QuizProgressRepository {
  final saves = <(QuizKey, QuizProgress)>[];
  final clears = <QuizKey>[];
  final loads = <QuizKey>[];
  Completer<QuizProgress?>? pending;
  @override
  QuizProgress? cached(QuizKey key) => null;
  @override
  Future<QuizProgress?> load(QuizKey key) async {
    loads.add(key);
    return pending?.future;
  }

  @override
  Future<void> save(QuizKey key, QuizProgress value) async {
    saves.add((key, value));
  }

  @override
  Future<void> clear(QuizKey key, {required bool remote}) async {
    clears.add(key);
  }
}

const question = Question(
  id: '1',
  question: 'fixture',
  options: {'A': '1', 'B': '2'},
  correctOption: 'A',
  description: 'fixture',
);
const load = LoadQuizEvent(
  [question],
  subcategory: 'hazMat',
  initialLanguage: 'es',
);
const answer = AnswerQuestionEvent('fixture', 'A');

void main() {
  late UserHolder user;
  late _Progress storage;
  late CDLTestsBloc bloc;
  setUp(() {
    user = UserHolder()..setUid('first');
    storage = _Progress();
    bloc = CDLTestsBloc(storage, user);
  });
  tearDown(() async {
    if (!bloc.isClosed) await bloc.close();
  });
  Future<void> dispatch(AbstractCDLTestsEvent event) async {
    final next = bloc.stream.firstWhere((s) => s is QuizLoadedState);
    bloc.add(event);
    await next.timeout(const Duration(seconds: 3));
  }

  test('all existing collection names remain unchanged', () {
    expect(['en', 'ru', 'uk', 'es'].map(QuizCollections.forLanguage), [
      'CDLTests',
      'CDLTestsRu',
      'CDLTestsUk',
      'CDLTestsEs',
    ]);
  });
  test(
    'answer saves once in the language and account of the attempt',
    () async {
      await dispatch(load);
      await dispatch(answer);
      bloc.add(answer);
      await bloc.close();
      final (key, value) = storage.saves.single;
      expect(key.uid, 'first');
      expect(key.language, 'es');
      expect(value.language, 'es');
      expect(value.answers, {'fixture': 'A'});
    },
  );
  test('selection can change and only confirmation saves the answer', () async {
    await dispatch(load);
    await dispatch(const SelectOptionEvent('1', 'B'));
    expect((bloc.state as QuizLoadedState).pendingOption, 'B');
    await dispatch(const SelectOptionEvent('1', 'A'));
    final pending = bloc.state as QuizLoadedState;
    expect(pending.pendingOption, 'A');
    expect(pending.score.answered, 0);
    expect(storage.saves, isEmpty);
    await dispatch(answer);
    expect((bloc.state as QuizLoadedState).pendingOption, isNull);
    bloc.add(const SelectOptionEvent('1', 'B'));
    bloc.add(answer);
    await bloc.close();
    expect(storage.saves.single.$2.answers, {'fixture': 'A'});
  });
  test('guest progress cannot transfer to a later login', () async {
    user.setUid(null);
    await dispatch(load);
    await dispatch(answer);
    user.setUid('second');
    bloc.add(const SaveQuizProgressEvent());
    await bloc.close();
    expect(storage.loads.single.uid, isNull);
    expect(storage.saves.single.$1.uid, isNull);
  });
  test('changing account cannot redirect saves or resets', () async {
    await dispatch(load);
    user.setUid('second');
    bloc.add(const SaveQuizProgressEvent());
    await dispatch(const ResetQuizEvent());
    expect(storage.saves, isEmpty);
    expect(storage.clears, isEmpty);
  });
  test('completion keeps the attempt and review never overwrites it', () async {
    await dispatch(load);
    await dispatch(const AnswerQuestionEvent('fixture', 'B'));
    await dispatch(const NextQuestionsEvent());
    final result = bloc.state as QuizLoadedState;
    expect(result.view, QuizView.result);
    expect(result.score.passed, isFalse);
    expect(storage.clears, isEmpty);
    await dispatch(const ReviewMistakeEvent(0));
    expect((bloc.state as QuizLoadedState).view, QuizView.review);
    await dispatch(const ReviewMistakeEvent(null));
    expect(bloc.state, result);
    await dispatch(WorkOnMistakesEvent());
    await dispatch(answer);
    expect(storage.saves.last.$2.answers, {'fixture': 'B'});
    expect(storage.clears, isEmpty);
  });

  test(
    'restart resets answers, selection and timer and allows a new attempt',
    () async {
      await dispatch(load);
      await dispatch(answer);
      await dispatch(const NextQuestionsEvent());
      await dispatch(const ResetQuizEvent());
      final reset = bloc.state as QuizLoadedState;
      expect(reset.view, QuizView.practice);
      expect(reset.userAnswers, isEmpty);
      expect(reset.pendingOption, isNull);
      expect(bloc.elapsed, Duration.zero);
      expect(storage.clears, hasLength(1));
      await dispatch(answer);
      expect((bloc.state as QuizLoadedState).score.correct, 1);
    },
  );
  test('a delayed read cannot replace a newer quiz', () async {
    final pending = Completer<QuizProgress?>();
    storage.pending = pending;
    bloc.add(load);
    await Future<void>.delayed(Duration.zero);
    storage.pending = null;
    await dispatch(const LoadQuizEvent([question], subcategory: 'tanker'));
    pending.complete(
      QuizProgress(
        page: 0,
        answers: {'fixture': 'B'},
        elapsed: const Duration(seconds: 80),
        language: 'es',
      ),
    );
    await Future<void>.delayed(Duration.zero);
    expect((bloc.state as QuizLoadedState).userAnswers, isEmpty);
    expect(bloc.elapsed, Duration.zero);
  });
}
