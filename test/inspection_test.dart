import 'package:cdl_pro/data/impl/inspection_recordings.dart';
import 'package:cdl_pro/domain/models/pre_trip_inspection_model.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:cdl_pro/presentation/blocs/inspection_speech_cubit.dart';
import 'dart:async';
import 'package:cdl_pro/data/impl/study_catalog_repository.dart';
import 'package:cdl_pro/presentation/blocs/inspection_cubit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'four speed taps restore normal playback without restarting a track',
    () async {
      const channel = MethodChannel('cdl_pro/inspection_speech');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final calls = <MethodCall>[];
      final playback = Completer<bool>();
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'play') return playback.future;
        return true;
      });
      final speech = InspectionSpeechCubit(
        recordings: await InspectionRecordings.load(),
      );
      addTearDown(() async {
        await speech.close();
        messenger.setMockMethodCallHandler(channel, null);
      });
      final step =
          (await StudyCatalogRepository.bundledInspection()).first.steps.first;
      final playing = speech.toggle(step.en, 'en', scene: step.scene);
      expect(calls.single.arguments['speed'], 1.0);
      for (final rate in [0.85, 0.7, 0.5, 1.0]) {
        await speech.cycleSpeed();
        expect(speech.state.speed.factor, rate);
        expect(speech.state.status, SpeechStatus.reading);
        expect(calls.last.method, 'setSpeed');
        expect(calls.last.arguments, rate);
      }
      expect(calls, hasLength(5));
      playback.complete(true);
      await playing;
      await speech.cycleSpeed();
      expect(calls, hasLength(5));
      await speech.toggle(step.ru, 'ru', scene: step.scene);
      expect(calls.last.method, 'speak');
      expect(calls.last.arguments['speed'], 0.85);
      expect(speech.state.speed.factor, 0.85);
    },
  );

  test('initial cache cannot restore obsolete pressure checks', () async {
    final raw = await rootBundle.loadString(
      'assets/DB/trip_inspection/pre_trip_inspection.json',
    );
    final local = jsonDecode(raw);
    final cached = jsonDecode(raw);
    bool accepted() => StudyCatalogRepository.matchesBundledChecks(
      StudyCatalogRepository.decodeInspection([cached]),
      local,
    );
    expect(accepted(), isTrue);
    final steps = cached['pre_trip_inspection'][0]['steps'];
    steps[0]['en'] = 'Updated';
    expect(accepted(), isTrue);
    steps[2]['ru'] = 'Obsolete';
    expect(accepted(), isFalse);
  });
  test(
    'default player uses all eight bundled English recordings and reads translations and changed text',
    () async {
      const channel = MethodChannel('cdl_pro/inspection_speech');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final speech = InspectionSpeechCubit();
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return true;
      });
      addTearDown(() async {
        await speech.close();
        messenger.setMockMethodCallHandler(channel, null);
      });
      final steps =
          (await StudyCatalogRepository.bundledInspection()).first.steps;
      for (final (i, step) in steps.indexed) {
        await speech.toggle(step.en, 'en', scene: step.scene);
        expect(calls.last.method, 'play');
        final path = 'assets/audio/pretripaudios/airbrake/step${i + 1}.mp3';
        expect(calls.last.arguments['asset'], path);
        expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0));
      }
      await speech.toggle(steps.first.ru, 'ru', scene: steps.first.scene);
      expect(calls.last.method, 'speak');
      expect(calls.last.arguments['language'], 'ru-RU');
      await speech.toggle('Revised', 'en', scene: steps.first.scene);
      expect(calls.last.method, 'speak');
      expect(calls.last.arguments['text'], 'Revised');
      expect(calls, hasLength(10));
    },
  );
  test(
    'every checklist track matches its chapter and transcript after reordering',
    () async {
      final catalog = await InspectionRecordings.load();
      final chapters = await StudyCatalogRepository.bundledInspection();
      final paths = <String>{};
      for (final chapter in chapters.skip(1)) {
        final folder =
            chapter.chapterId == 2 ? 'incabinspaction' : 'pretripinspaction';
        for (final (index, step) in chapter.steps.indexed.toList().reversed) {
          final path = catalog.lookup(
            null,
            'en',
            step.en,
            chapterId: chapter.chapterId,
          );
          expect(
            path,
            'assets/audio/pretripaudios/$folder/step${index + 1}.mp3',
          );
          expect(paths.add(path!), isTrue);
          expect((await rootBundle.load(path)).lengthInBytes, greaterThan(0));
          expect(catalog.lookup(null, 'en', step.en, chapterId: 1), isNull);
          expect(
            catalog.lookup(null, 'ru', step.en, chapterId: chapter.chapterId),
            isNull,
          );
          expect(
            catalog.lookup(
              null,
              'en',
              '${step.en} revised',
              chapterId: chapter.chapterId,
            ),
            isNull,
          );
        }
      }
      expect(paths, hasLength(52));
    },
  );
  test(
    'a new step stops the previous recording and ignores its late completion',
    () async {
      const channel = MethodChannel('cdl_pro/inspection_speech');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final speech = InspectionSpeechCubit(
        recordings: await InspectionRecordings.load(),
      );
      final steps =
          (await StudyCatalogRepository.bundledInspection()).last.steps;
      final calls = <MethodCall>[];
      final first = Completer<bool>();
      final second = Completer<bool>();
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        if (call.method == 'stop') return null;
        return calls.length == 1 ? first.future : second.future;
      });
      addTearDown(() async {
        await speech.close();
        messenger.setMockMethodCallHandler(channel, null);
      });
      final one = speech.toggle(steps.first.en, 'en', chapterId: 3);
      final two = speech.toggle(steps.last.en, 'en', chapterId: 3);
      first.complete(false);
      await one;
      expect(speech.statusFor(steps.last.en, 'en'), SpeechStatus.reading);
      expect(speech.statusFor(steps.first.en, 'en'), SpeechStatus.idle);
      second.complete(true);
      await two;
      expect(calls.map((c) => c.method), ['play', 'stop', 'play']);
      expect(calls.last.arguments['asset'], endsWith('/step49.mp3'));
      expect(speech.state.status, SpeechStatus.idle);
    },
  );
  test('each English script matches its own Air Brake scene and MP3', () async {
    final scripts = jsonDecode(
      await rootBundle.loadString('assets/audio/air_scripts.json'),
    );
    final steps =
        (await StudyCatalogRepository.bundledInspection()).first.steps;
    final files = {
      for (var i = 1; i <= 8; i++)
        'assets/audio/pretripaudios/airbrake/step$i.mp3',
    };
    final available = InspectionRecordings(scripts, files);
    final missing = InspectionRecordings(scripts, {});
    for (final (i, step) in steps.indexed) {
      final scene = step.scene!;
      expect(
        available.lookup(scene, 'en', step.en),
        'assets/audio/pretripaudios/airbrake/step${i + 1}.mp3',
      );
      expect(missing.lookup(scene, 'en', step.en), isNull);
      expect(available.lookup(scene, 'en', 'updated'), isNull);
      expect(available.lookup(scene, 'ru', step.en), isNull);
    }
  });

  test(
    'recording plays first and only playback failure retries with speech',
    () async {
      const channel = MethodChannel('cdl_pro/inspection_speech');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final catalog = InspectionRecordings(
        {
          'chocks': {
            'en': {'text': 'Example', 'asset': 'test.mp3'},
          },
        },
        {'assets/audio/test.mp3'},
      );
      final speech = InspectionSpeechCubit(
        recordings: catalog,
        useRecordings: true,
      );
      final methods = <String>[];
      final stopped = Completer<bool>();
      messenger.setMockMethodCallHandler(channel, (call) async {
        methods.add(call.method);
        if (call.method == 'play') {
          expect(call.arguments['asset'], 'assets/audio/test.mp3');
          if (methods.length == 4) return stopped.future;
          return methods.length == 1;
        }
        return true;
      });
      addTearDown(() async {
        await speech.close();
        messenger.setMockMethodCallHandler(channel, null);
      });
      Future<void> play() =>
          speech.toggle('Example', 'en', scene: AirBrakeScene.chocks);
      await play();
      expect(methods, ['play']);
      await play();
      expect(methods, ['play', 'play', 'speak']);
      final pending = play();
      speech.stop();
      stopped.complete(false);
      await pending;
      expect(methods, ['play', 'play', 'speak', 'play', 'stop']);
      expect(speech.state.status, SpeechStatus.idle);
    },
  );
  test(
    'remote blank group recovers only missing rows and retains server text',
    () async {
      final raw = await rootBundle.loadString(
        'assets/DB/trip_inspection/pre_trip_inspection.json',
      );
      final remote = jsonDecode(raw);
      final sections = remote['pre_trip_inspection'];
      sections[2]['steps'][6] = {
        'en': '',
        'es': '',
        'uk': '',
        'ru': '',
        'pronunciation': '',
      };
      sections[0]['steps'][0]['en'] = 'Remote';
      final result = StudyCatalogRepository.decodeInspection([
        remote,
      ], local: jsonDecode(raw));
      expect(result.last.steps.length, 49);
      expect(result.first.steps.first.en, 'Remote');
      expect(result.first.steps.map((s) => s.scene).toSet(), hasLength(8));
      for (final step in result.first.steps) {
        expect(
          (await rootBundle.load(
            'assets/inspection/${step.scene!.name}.jpg',
          )).lengthInBytes,
          greaterThan(0),
        );
      }
    },
  );
  test(
    'stop cancels narration without a stale completion changing the next step',
    () async {
      const channel = MethodChannel('cdl_pro/inspection_speech');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      final speech = InspectionSpeechCubit(useRecordings: false);
      final reading = Completer<bool>();
      final calls = <MethodCall>[];
      messenger.setMockMethodCallHandler(channel, (call) async {
        calls.add(call);
        return calls.length == 1 ? reading.future : false;
      });
      addTearDown(() async {
        await speech.close();
        messenger.setMockMethodCallHandler(channel, null);
      });
      final first = speech.toggle('4 PSI', 'en', scene: AirBrakeScene.chocks);
      expect(speech.state.status, SpeechStatus.reading);
      speech.stop();
      await speech.toggle('Давление', 'ru');
      reading.complete(true);
      await first;
      expect(calls.map((e) => e.method), ['speak', 'stop', 'speak']);
      expect(calls.first.arguments['text'], '4 P S I');
      expect(calls.last.arguments['language'], 'ru-RU');
      expect(speech.state.status, SpeechStatus.unavailable);
    },
  );
  test(
    'all localized inspection steps including the nested group are readable',
    () async {
      final chapters = await StudyCatalogRepository.bundledInspection();
      expect(chapters.map((c) => c.steps.length), [8, 3, 49]);
      for (final step in chapters.expand((c) => c.steps)) {
        for (final field in [
          step.ru,
          step.uk,
          step.es,
          step.en,
          step.pronunciation,
        ]) {
          expect(field.trim(), isNotEmpty);
        }
      }
    },
  );
  test(
    'offline sections open by id and survive reordering and a failed refresh',
    () async {
      final chapters = await StudyCatalogRepository.bundledInspection();
      final updates = StreamController<InspectionSnapshot>.broadcast(
        sync: true,
      );
      addTearDown(updates.close);
      final cubit = InspectionCubit(
        () => updates.stream,
        fallback: () async => chapters,
      );
      addTearDown(cubit.close);
      cubit.open();
      await cubit.stream.firstWhere((s) => s.chapters.isNotEmpty);
      expect(cubit.state.cached, isTrue);
      cubit.select(chapters.first.chapterId);
      updates.add((chapters: chapters.reversed.toList(), cached: false));
      expect(cubit.state.selected, chapters.first);
      expect(cubit.state.cached, isFalse);
      updates.addError(StateError('Offline'));
      expect(cubit.state.cached, isTrue);
      cubit.back();
      expect(cubit.state.view, InspectionView.sections);
      cubit.back();
      expect(cubit.state.view, InspectionView.home);
      expect(updates.hasListener, isFalse);
    },
  );
}
