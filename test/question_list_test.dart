import 'dart:convert';
import 'dart:io';
import 'package:cdl_pro/core/utils/user_holder.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:cdl_pro/data/impl/study_catalog_repository.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:cdl_pro/presentation/blocs/question_list_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _NoStorage extends Fake implements QuizProgressRepository {
  @override
  Future<QuizProgress?> load(QuizKey key) async => null;
  @override
  Future<void> save(QuizKey key, QuizProgress value) async {}
  @override
  Future<void> clear(QuizKey key, {required bool remote}) async {}
}

void main() {
  final chapter =
      StudyCatalogRepository.decodeTests([
        jsonDecode(File('assets/DB/tests/tests_data.json').readAsStringSync()),
      ])!.chapters.generalKnowledge;
  final block = QuizBlock.forChapter(chapter).first;
  test(
    'opening questions clears only their dots without counting answers',
    () async {
      final cubit = QuestionListCubit(block, null);
      addTearDown(cubit.close);
      expect((cubit.state as QuestionsReady).opened, isEmpty);
      final quiz = CDLTestsBloc(_NoStorage(), UserHolder());
      addTearDown(quiz.close);
      final visits = quiz.stream.listen(cubit.onQuizState);
      addTearDown(visits.cancel);
      Future<void> send(AbstractCDLTestsEvent event) async {
        final loaded = quiz.stream.firstWhere((s) => s is QuizLoadedState);
        quiz.add(event);
        await loaded;
      }

      await send(
        LoadQuizEvent(
          block.questions,
          subcategory: 'general_knowledge',
          initialQuestionId: block.questions[3].id,
        ),
      );
      await send(PreviousQuestionsEvent());
      await send(const NextQuestionsEvent());
      await cubit.refresh();
      final result = cubit.state as QuestionsReady;
      expect(result.opened, {block.questions[2].id, block.questions[3].id});
      expect(result.percent, 0);
      expect(result.nextIndex, 0);
      expect(result.remaining, 50);
    },
  );
  test('guest starts empty without a repository', () async {
    final cubit = QuestionListCubit(block, null);
    addTearDown(cubit.close);
    final result = cubit.state as QuestionsReady;
    expect(result.percent, 0);
    expect(result.nextIndex, 0);
    expect(result.remaining, 50);
  });
  test(
    'marks correct and incorrect answers, ignoring obsolete option keys',
    () {
      final a = block.questions[0],
          b = block.questions[1],
          c = block.questions[2];
      final result = QuestionsReady.fromBlock(
        block,
        QuizProgress(
          page: 0,
          language: 'en',
          elapsed: Duration.zero,
          answers: {
            a.question: a.correctOption,
            b.question: b.options.keys.firstWhere(
              (key) => key != b.correctOption,
            ),
            c.question: 'missing-option',
          },
        ),
      );
      expect(result.correctById, {a.id: true, b.id: false});
      expect(result.nextIndex, 2);
      expect(result.percent, 4);
    },
  );
  test('saved answers map to stable IDs and continuation fills gaps', () async {
    final answers = <String, String>{
      for (final q in block.questions.take(16))
        q.question: q.options.keys.first,
    };
    final cubit = QuestionListCubit(
      block,
      () async => QuizProgress(
        page: 4,
        answers: answers,
        elapsed: Duration.zero,
        language: 'en',
      ),
    );
    addTearDown(cubit.close);
    final result = await cubit.stream.first as QuestionsReady;
    expect(result.percent, 32);
    expect(result.nextIndex, 16);
    expect(result.remaining, 34);
    expect(
      result.answered.toSet(),
      block.questions.take(16).map((q) => q.id).toSet(),
    );
    answers.remove(block.questions[3].question);
    await cubit.refresh();
    expect((cubit.state as QuestionsReady).nextIndex, 3);
    for (final q in block.questions) {
      answers[q.question] = q.correctOption;
    }
    await cubit.refresh();
    expect((cubit.state as QuestionsReady).nextIndex, isNull);
    expect((cubit.state as QuestionsReady).percent, 100);
  });
  test(
    'a failed read can be retried without resetting saved answers',
    () async {
      var offline = true;
      final first = block.questions.first;
      final cubit = QuestionListCubit(block, () async {
        if (offline) throw StateError('Offline');
        return QuizProgress(
          page: 0,
          answers: {first.question: first.correctOption},
          language: 'en',
          elapsed: Duration.zero,
        );
      });
      addTearDown(cubit.close);
      expect(await cubit.stream.first, isA<QuestionsFailed>());
      offline = false;
      await cubit.refresh();
      expect((cubit.state as QuestionsReady).nextIndex, 1);
    },
  );
}
