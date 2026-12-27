import 'dart:convert';
import 'dart:io';
import 'package:cdl_pro/data/impl/study_catalog_repository.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:cdl_pro/presentation/blocs/question_list_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final chapter =
      StudyCatalogRepository.decodeTests([
        jsonDecode(File('assets/DB/tests/tests_data.json').readAsStringSync()),
      ])!.chapters.generalKnowledge;
  final block = QuizBlock.forChapter(chapter).first;
  test('guest starts empty without a repository', () async {
    final cubit = QuestionListCubit(block, null);
    addTearDown(cubit.close);
    final result = cubit.state as QuestionsReady;
    expect(result.percent, 0);
    expect(result.nextIndex, 0);
    expect(result.remaining, 50);
  });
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
    expect(result.answered, block.questions.take(16).map((q) => q.id).toSet());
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
}
