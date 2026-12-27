import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'question_list_cubit.dart';

enum ChapterLoad { loading, ready, failed }

class ChapterProgress {
  ChapterProgress(this.phase, Map<QuizBlock, QuestionsReady> values)
    : byBlock = Map.unmodifiable(values),
      answered = values.values.expand((value) => value.answered).toSet().length;

  final ChapterLoad phase;
  final Map<QuizBlock, QuestionsReady> byBlock;
  final int answered;

  Iterable<({int? number, int answered, int total, int correct})>
  get attempts sync* {
    for (final entry in byBlock.entries) {
      final result = entry.value;
      if (result.answered.isEmpty) continue;
      // A single-block category shares its persisted key with the full quiz.
      if (entry.key.number == null &&
          byBlock.keys.any(
            (b) => b.number != null && b.questions.length == result.total,
          )) {
        continue;
      }
      yield (
        number: entry.key.number,
        answered: result.answered.length,
        total: result.total,
        correct: result.correctById.values.where((right) => right).length,
      );
    }
  }

  // The full quiz is an independent attempt, never an extra numbered block.
  int? destination(List<QuizBlock> blocks, bool premium) {
    int? first, untouched;
    for (var i = 0; i < blocks.length; i++) {
      final block = blocks[i];
      if (block.number == null || block.requiresPremium && !premium) continue;
      first ??= i;
      final progress = byBlock[block];
      if (progress == null || progress.remaining == 0) continue;
      if (progress.answered.isNotEmpty) return i;
      untouched ??= i;
    }
    return untouched ?? first;
  }
}

class ChapterProgressCubit extends Cubit<ChapterProgress> {
  ChapterProgressCubit({
    required this.blocks,
    required this.category,
    required this.language,
    required this.uid,
    required this.repository,
  }) : super(ChapterProgress(ChapterLoad.loading, {})) {
    refresh();
  }
  final List<QuizBlock> blocks;
  final String category, language;
  final String? uid;
  final QuizProgressRepository? repository;

  Future<void> refresh() async {
    final values = <QuizBlock, QuestionsReady>{};
    final user = uid;
    final repo = repository;
    try {
      final refreshIds = <QuizBlock, String>{};
      for (final block in blocks) {
        if (repo == null) {
          values[block] = QuestionsReady.fromBlock(block, null);
          continue;
        }
        final id = legacyQuizId(block.questions, category);
        final cached = repo.cached((
          uid: user,
          category: category,
          language: language,
          quizId: id,
        ));
        if (user != null) refreshIds[block] = id;
        if (user == null || cached?.language == language) {
          values[block] = QuestionsReady.fromBlock(block, cached);
        }
      }
      if (refreshIds.isNotEmpty) {
        emit(ChapterProgress(ChapterLoad.loading, values));
        final remote = await repo!.refreshAttempts(
          uid: user!,
          category: category,
          language: language,
          quizIds: refreshIds.values.toSet(),
        );
        if (isClosed) return;
        for (final entry in refreshIds.entries) {
          final saved =
              remote[entry.value] ??
              repo.cached((
                uid: user,
                language: language,
                category: category,
                quizId: entry.value,
              ));
          values[entry.key] = QuestionsReady.fromBlock(
            entry.key,
            saved?.language == language ? saved : null,
          );
        }
      }
      emit(
        ChapterProgress(ChapterLoad.ready, {
          for (final block in blocks) block: values[block]!,
        }),
      );
    } catch (error) {
      if (isClosed) return;
      reportFailure('Read chapter progress', error);
      emit(ChapterProgress(ChapterLoad.failed, values));
    }
  }
}
