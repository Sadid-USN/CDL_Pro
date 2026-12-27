import 'dart:convert';
import 'dart:io';

import 'package:cdl_pro/core/extensions/chapters_extentions.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:flutter_test/flutter_test.dart';

import '../tool/progress_preview.dart';

void main() {
  const quotas = {
    'general_knowledge': (800, 50),
    'combination': (190, 25),
    'airBrakes': (150, 25),
    'tanker': (107, 20),
    'doubleAndTriple': (80, 20),
    'hazMat': (60, 30),
  };
  const originals = String.fromEnvironment('ORIGINAL_DIR');
  const source = String.fromEnvironment('CATALOG_DIR');
  for (final locale in ['en', 'ru', 'uk', 'es']) {
    test(
      'every $locale question has a usable answer and a stable chapter ID',
      () {
        final suffix = locale == 'en' ? '' : '_$locale';
        final filename = locale == 'en' ? 'tests_data' : 'tests$suffix';
        final path =
            source.isEmpty
                ? 'assets/DB/tests$suffix/$filename.json'
                : '$source/$locale.json';
        final model = TestsDataModel.fromJson(
          jsonDecode(File(path).readAsStringSync()),
        );
        final chapters = model.chapters.toMap();
        final previous =
            originals.isEmpty
                ? null
                : TestsDataModel.fromJson(
                  jsonDecode(
                    File('$originals/$locale.json').readAsStringSync(),
                  ),
                ).chapters.toMap();
        for (final entry in quotas.entries) {
          final chapter = chapters[entry.key]!;
          expect((chapter.total, chapter.freeLimit), entry.value);
          final ids = <String>{};
          for (final item in chapter.questions.entries) {
            final q = item.value;
            final location = '$locale/${entry.key}/${item.key}';
            expect(q.id == item.key && ids.add(q.id), isTrue, reason: location);
            expect(
              q.question.trim().isNotEmpty && q.description.trim().isNotEmpty,
              isTrue,
              reason: location,
            );
            expect(
              q.options.containsKey(q.correctOption),
              isTrue,
              reason: location,
            );
          }
          if (previous != null) {
            final original = previous[entry.key]!.parsedQuestions;
            final answers = {
              for (final q in original) q.question: q.correctOption,
            };
            final result = previewProgress(
              original: original,
              revised: chapter.parsedQuestions,
              answersByPrompt: answers,
            );
            for (final q in original) {
              if (result.answersById.containsKey(q.id)) {
                expect(result.answersById[q.id] == q.correctOption, isTrue);
              }
            }
            if (entry.key == 'hazMat') expect(result.unresolved, 0);
          }
          if (entry.key == 'hazMat') {
            expect(
              chapter.parsedQuestions.map((q) => q.id),
              List.generate(60, (i) => '${i + 1}'),
            );
          }
        }
      },
    );
  }
}
