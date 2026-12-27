import 'dart:convert';
import 'dart:io';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:cdl_pro/data/impl/study_catalog_repository.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:cdl_pro/presentation/blocs/chapter_progress_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repository extends Fake implements QuizProgressRepository {
  final cachedValues = <QuizKey, QuizProgress>{};
  final remote = <String, QuizProgress>{};
  final requests = <Set<String>>[];
  bool fail = false;
  @override
  QuizProgress? cached(QuizKey key) => cachedValues[key];
  @override
  Future<Map<String, QuizProgress>> refreshAttempts({
    required String uid,
    required String category,
    required String language,
    required Set<String> quizIds,
  }) async {
    requests.add(quizIds);
    if (fail) throw StateError('offline');
    return remote;
  }
}

void main() {
  final chapter =
      StudyCatalogRepository.decodeTests([
        jsonDecode(File('assets/DB/tests/tests_data.json').readAsStringSync()),
      ])!.chapters.generalKnowledge;
  final blocks = QuizBlock.forChapter(chapter);
  const category = 'general_knowledge';
  QuizKey key(int i) => (
    uid: 'fixture',
    category: category,
    language: 'en',
    quizId: legacyQuizId(blocks[i].questions, category),
  );
  QuizProgress saved(int i, int count) => QuizProgress(
    page: 0,
    answers: {
      for (final q in blocks[i].questions.take(count))
        q.question: q.correctOption,
    },
    elapsed: Duration.zero,
    language: 'en',
  );
  ChapterProgressCubit create(_Repository? repo) {
    final cubit = ChapterProgressCubit(
      blocks: blocks,
      category: category,
      language: 'en',
      uid: repo == null ? null : 'fixture',
      repository: repo,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  test('guest starts in first free block without storage', () {
    final state = create(null).state;
    expect(state.answered, 0);
    expect(state.byBlock.length, 17);
    expect(state.destination(blocks, false), 0);
  });
  test(
    'progress combines stable IDs once across the full quiz and numbered blocks',
    () async {
      final repo = _Repository();
      repo.cachedValues[key(0)] = saved(0, 16);
      repo.remote[key(16).quizId] = saved(16, 10);
      final cubit = create(repo);
      final state = await cubit.stream.first;
      expect(state.answered, 16);
      expect(state.byBlock[blocks.first]!.percent, 32);
      expect(state.byBlock[blocks.first]!.remaining, 34);
      expect(repo.requests.single, contains(key(0).quizId));
      expect(state.destination(blocks, false), 0);
      repo.cachedValues[key(0)] = saved(0, 50);
      repo.remote[key(2).quizId] = saved(2, 1);
      await cubit.refresh();
      expect(cubit.state.answered, 51);
      expect(cubit.state.attempts.map((a) => a.number), [1, 3, null]);
      expect(cubit.state.destination(blocks, true), 2);
      expect(cubit.state.destination(blocks, false), 0);
    },
  );
  test(
    'a shared single-block and full quiz key has one history entry',
    () async {
      final question = blocks.first.questions.first;
      final single = QuizBlock.forChapter(
        TestChapter(
          freeLimit: 1,
          total: 1,
          questions: {question.id: question},
          parsedQuestions: [question],
        ),
      );
      final repo = _Repository();
      repo.remote[legacyQuizId(single.first.questions, category)] = saved(0, 1);
      final cubit = ChapterProgressCubit(
        blocks: single,
        category: category,
        language: 'en',
        uid: 'fixture',
        repository: repo,
      );
      addTearDown(cubit.close);
      final state = await cubit.stream.first;
      expect(state.attempts.single, (
        number: 1,
        answered: 1,
        total: 1,
        correct: 1,
      ));
    },
  );
  test('failed load retains local progress and can retry', () async {
    final repo = _Repository()..fail = true;
    repo.cachedValues[key(0)] = saved(0, 16);
    final cubit = create(repo);
    final failed = await cubit.stream.first;
    expect(failed.phase, ChapterLoad.failed);
    expect(failed.byBlock[blocks.first]!.answered, hasLength(16));
    repo.fail = false;
    await cubit.refresh();
    expect(cubit.state.phase, ChapterLoad.ready);
  });
}
