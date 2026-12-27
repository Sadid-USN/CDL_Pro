import 'dart:convert';
import 'package:cdl_pro/core/utils/user_holder.dart';
import 'package:cdl_pro/data/impl/quiz_progress_repository_impl.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoNetwork extends Fake implements FirebaseFirestore {}

final questions = List.generate(
  10,
  (i) => Question(
    id: '$i',
    question: 'prompt-$i',
    options: const {'a': 'one', 'b': 'two'},
    correctOption: 'a',
    description: 'fixture',
  ),
);

Future<QuizLoadedState> send(
  CDLTestsBloc bloc,
  AbstractCDLTestsEvent event,
) async {
  final loaded = bloc.stream.firstWhere((s) => s is QuizLoadedState);
  bloc.add(event);
  return await loaded as QuizLoadedState;
}

void main() {
  late SharedPreferences prefs;
  late UserHolder user;
  late CDLTestsBloc bloc;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    user = UserHolder();
    bloc = CDLTestsBloc(QuizProgressRepositoryImpl(prefs, _NoNetwork()), user);
  });
  tearDown(() async {
    if (!bloc.isClosed) await bloc.close();
  });

  test(
    'opened question IDs are local to the account, language and quiz',
    () async {
      final repo = QuizProgressRepositoryImpl(prefs, _NoNetwork());
      const key = (
        uid: 'fixture',
        category: 'hazMat',
        language: 'en',
        quizId: 'quiz',
      );
      await repo.saveOpenedQuestions(key, {'q1', 'q4'});
      expect(
        QuizProgressRepositoryImpl(prefs, _NoNetwork()).openedQuestions(key),
        {'q1', 'q4'},
      );
      expect(
        repo.openedQuestions((
          uid: 'second',
          category: 'hazMat',
          language: 'en',
          quizId: 'quiz',
        )),
        isEmpty,
      );
      expect(
        repo.openedQuestions((
          uid: 'fixture',
          category: 'hazMat',
          language: 'ru',
          quizId: 'quiz',
        )),
        isEmpty,
      );
      expect(
        repo.openedQuestions((
          uid: 'fixture',
          category: 'hazMat',
          language: 'en',
          quizId: 'other',
        )),
        isEmpty,
      );
      expect(repo.cached(key), isNull);
    },
  );
  test(
    'question list distinguishes an unavailable read from a new attempt',
    () async {
      final repo = QuizProgressRepositoryImpl(prefs, _NoNetwork());
      const key = (
        uid: 'fixture',
        category: 'hazMat',
        language: 'en',
        quizId: 'quiz',
      );
      await expectLater(
        repo.readProgress(key),
        throwsA(isA<UnimplementedError>()),
      );
      await prefs.setInt('fixture_hazMat_quiz_currentPage', 1);
      expect((await repo.readProgress(key))?.page, 1);
    },
  );

  test('legacy attempts still restore with their saved language', () async {
    user.setUid('fixture');
    final id =
        'hazMat_${questions.first.question.hashCode}_${questions.last.question.hashCode}_10';
    expect(bloc.generateQuizIdForQuestions(questions, 'hazMat'), id);
    final key = 'fixture_hazMat_$id';
    await prefs.setInt('${key}_currentPage', 3);
    await prefs.setInt('${key}_elapsedTime', 41);
    await prefs.setString('${key}_language', 'uk');
    await prefs.setString('${key}_userAnswers', jsonEncode({'prompt-1': 'b'}));
    final restored = bloc.timerStream.firstWhere((d) => d.inSeconds == 41);
    final state = await send(
      bloc,
      LoadQuizEvent(questions, subcategory: 'hazMat'),
    );
    expect(state.currentPage, 3);
    expect(state.userAnswers, {'prompt-1': 'b'});
    expect(await restored, const Duration(seconds: 41));
    final selected = await send(
      bloc,
      LoadQuizEvent(questions, subcategory: 'hazMat', initialQuestionId: '7'),
    );
    expect(selected.currentPage, 7);
    expect(selected.userAnswers, state.userAnswers);
    expect(selected.allQuestions, questions);
    expect(bloc.elapsed.inSeconds, 41);
  });

  test(
    'starting at the end returns to skipped questions before finishing',
    () async {
      final last = await send(
        bloc,
        LoadQuizEvent(questions, subcategory: 'hazMat', initialQuestionId: '9'),
      );
      expect(last.currentPage, 9);
      await send(bloc, const AnswerQuestionEvent('prompt-9', 'b'));
      final next = await send(bloc, const NextQuestionsEvent());
      expect(next.currentPage, 0);
      expect(next.quizCompleted, isFalse);
      expect(next.userAnswers, {'prompt-9': 'b'});
    },
  );

  test('forward and backward navigation preserve the answers', () async {
    await send(bloc, LoadQuizEvent(questions, subcategory: 'hazMat'));
    await send(bloc, const AnswerQuestionEvent('prompt-0', 'a'));
    expect((await send(bloc, const NextQuestionsEvent())).currentPage, 1);
    final back = await send(bloc, PreviousQuestionsEvent());
    expect(back.currentPage, 0);
    expect(back.userAnswers, {'prompt-0': 'a'});
    final reset = await send(bloc, const ResetQuizEvent());
    expect(reset.userAnswers, isEmpty);
    expect(reset.currentPage, 0);
    expect(prefs.getKeys(), isEmpty);
  });

  test(
    'scoring counts omissions and uses the existing 90 percent boundary',
    () async {
      await send(bloc, LoadQuizEvent(questions, subcategory: 'hazMat'));
      for (var i = 0; i < 9; i++) {
        await send(bloc, AnswerQuestionEvent('prompt-$i', 'a'));
        if (i == 7) expect(bloc.calculateResults()['passed'], isFalse);
        await send(bloc, const NextQuestionsEvent());
      }
      expect(bloc.calculateResults(), {
        'total': 10,
        'correct': 9,
        'wrong': 1,
        'percentage': 90.0,
        'passed': true,
      });
      final done = await send(bloc, const NextQuestionsEvent());
      expect(done.quizCompleted, isTrue);
      expect(done.currentPage, 9);
    },
  );
  test('start, stop, resume and close own exactly one timer', () async {
    await send(bloc, LoadQuizEvent(questions, subcategory: 'hazMat'));
    final ticks = <Duration>[];
    final sub = bloc.timerStream.listen(ticks.add);
    bloc.add(StartTimerEvent());
    await bloc.timerStream.first.timeout(const Duration(seconds: 5));
    bloc.add(StopTimerEvent());
    await Future<void>.delayed(const Duration(milliseconds: 1100));
    expect(ticks, [const Duration(seconds: 1)]);
    bloc.add(StartTimerEvent());
    await bloc.timerStream.first.timeout(const Duration(seconds: 5));
    expect(ticks.last.inSeconds, 2);
    await sub.cancel();
    await bloc.close();
  });
}
