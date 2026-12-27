import 'package:cdl_pro/core/utils/enums.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/core/extensions/chapters_extentions.dart';

import 'package:cdl_pro/data/impl/study_catalog_repository.dart';
import 'package:cdl_pro/presentation/blocs/test_catalog_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final language in AppLanguage.values) {
    test('startup asset for $language loads all categories', () async {
      final model = await StudyCatalogRepository.bundled(language);
      expect(model.chapters.toMap(), hasLength(6));
    });
  }
  test('switching language ignores the previous pending asset', () async {
    final old = Completer<TestsDataModel>();
    final current = Completer<TestsDataModel>();
    var asset = old;
    final cubit = TestCatalogCubit(
      () => const Stream.empty(),
      fallback: () => asset.future,
    );
    addTearDown(cubit.close);
    asset = current;
    cubit.restart();
    final model = await StudyCatalogRepository.bundled(AppLanguage.english);
    old.complete(model);
    await Future<void>.delayed(Duration.zero);
    expect(cubit.state, isA<CatalogLoading>());
    current.complete(model);
    expect(await cubit.stream.first, isA<CatalogReady>());
  });
  final data =
      jsonDecode(File('assets/DB/tests/tests_data.json').readAsStringSync())
          as Map<String, dynamic>;
  test('blocks preserve order, free quota and the separate full quiz', () {
    final chapters = StudyCatalogRepository.decodeTests([data])!.chapters;
    for (final chapter in chapters.toMap().values) {
      final blocks = QuizBlock.forChapter(chapter);
      final ranges = blocks.where((block) => block.number != null);
      expect(
        ranges.expand((block) => block.questions),
        orderedEquals(chapter.questions.values),
      );
      expect(
        ranges.where((block) => !block.requiresPremium).single.questions,
        orderedEquals(chapter.questions.values.take(chapter.freeLimit)),
      );
      expect(blocks.last.number, isNull);
      expect(blocks.last.requiresPremium, isTrue);
      expect(blocks.last.questions, orderedEquals(chapter.questions.values));
    }
    expect(QuizBlock.forChapter(chapters.generalKnowledge), hasLength(17));
    expect(QuizBlock.forChapter(chapters.hazMat).map((block) => block.range), [
      '1–30',
      '31–60',
      '1–60',
    ]);
    expect(
      QuizBlock.forChapter(chapters.combination).last.questions.length,
      chapters.combination.questions.length,
    );
  });
  test('startup fallback cannot replace a newer live catalog', () async {
    final live = StreamController<CatalogSnapshot>();
    final bundled = Completer<TestsDataModel>();
    final cubit = TestCatalogCubit(
      () => live.stream,
      fallback: () => bundled.future,
    );
    final model = StudyCatalogRepository.decodeTests([data])!;
    live.add((model: model, cached: false));
    await cubit.stream.first;
    bundled.complete(StudyCatalogRepository.decodeTests([data])!);
    await Future<void>.delayed(Duration.zero);
    expect((cubit.state as CatalogReady).data.model, same(model));
    await cubit.close();
    await live.close();
  });
  test(
    'offline startup serves bundled questions then switches to live data',
    () async {
      final live = StreamController<CatalogSnapshot>();
      final model = StudyCatalogRepository.decodeTests([data])!;
      final cubit = TestCatalogCubit(
        () => live.stream,
        fallback: () async => model,
      );
      expect((await cubit.stream.first as CatalogReady).data.cached, isTrue);
      live.add((model: null, cached: true));
      live.add((model: model, cached: false));
      expect((await cubit.stream.first as CatalogReady).data.cached, isFalse);
      await cubit.close();
      await live.close();
    },
  );
  test(
    'catalog is decoded once per data change and cleared on removal',
    () async {
      final events =
          await StudyCatalogRepository.decodeUpdates(
            Stream.fromIterable([
              (documents: <Object?>[data], cached: true),
              (documents: null, cached: false),
              (documents: <Object?>[], cached: false),
            ]),
          ).toList();
      expect(events.first.model!.chapters.hazMat.total, 60);
      expect(events[1].model, same(events.first.model));
      expect(events[1].cached, isFalse);
      expect(events.last.model, isNull);
    },
  );
  test('selects the study document even when it is not first', () {
    final model = StudyCatalogRepository.decodeTests([{}, data])!;
    expect(model.chapters.hazMat.total, 60);
    expect(model.chapters.hazMat.freeLimit, 30);
    expect(model.chapters.combination.total, 190);
    expect(StudyCatalogRepository.decodeTests([]), isNull);
    expect(
      () => StudyCatalogRepository.decodeTests([data, data]),
      throwsFormatException,
    );
    expect(
      () => StudyCatalogRepository.decodeTests([
        {'chapters': null},
      ]),
      throwsFormatException,
    );
  });
  test(
    'cached, failed and refreshed snapshots stay separate and cancel on close',
    () async {
      final source = StreamController<CatalogSnapshot>(sync: true);
      final cubit = TestCatalogCubit(() => source.stream);
      expect(cubit.state, isA<CatalogLoading>());
      source.add((model: null, cached: true));
      expect((cubit.state as CatalogReady).data.cached, isTrue);
      source.addError(const FormatException());
      expect(cubit.state, isA<CatalogFailed>());
      source.add((
        model: StudyCatalogRepository.decodeTests([data]),
        cached: false,
      ));
      expect((cubit.state as CatalogReady).data.model, isNotNull);
      await cubit.close();
      expect(source.hasListener, isFalse);
      await source.close();
    },
  );
  test('refresh keeps the offline catalog until the server responds', () async {
    final first = StreamController<CatalogSnapshot>(sync: true);
    final next = StreamController<CatalogSnapshot>(sync: true);
    var source = first;
    final cubit = TestCatalogCubit(() => source.stream);
    addTearDown(cubit.close);
    final model = StudyCatalogRepository.decodeTests([data])!;
    first.add((model: model, cached: true));
    source = next;
    cubit.retry();
    expect(first.hasListener, isFalse);
    expect((cubit.state as CatalogReady).data.model, same(model));
    next.add((model: null, cached: true));
    expect((cubit.state as CatalogReady).data.model, same(model));
    next.add((model: model, cached: false));
    expect((cubit.state as CatalogReady).data.cached, isFalse);
    await first.close();
    await next.close();
  });
  test('retry replaces the failed subscription only once', () async {
    final streams = <StreamController<CatalogSnapshot>>[];
    final cubit = TestCatalogCubit(() {
      final source = StreamController<CatalogSnapshot>(sync: true);
      streams.add(source);
      return source.stream;
    });
    streams.single.addError(const FormatException());
    cubit.retry();
    cubit.retry();
    expect(streams, hasLength(2));
    expect(streams.first.hasListener, isFalse);
    expect(cubit.state, isA<CatalogLoading>());
    await cubit.close();
    for (final source in streams) {
      await source.close();
    }
  });
}
