import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:cdl_pro/data/impl/study_catalog_repository.dart';
import 'package:cdl_pro/presentation/blocs/road_sign_bloc/road_sign.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final signs = StudyCatalogRepository.decodeSigns([
    jsonDecode(File('assets/DB/road_signs/road_signs.json').readAsStringSync()),
  ]);
  test(
    'All sign images decode and every language uses balanced stable option IDs',
    () async {
      final index = Map<String, String>.from(
        jsonDecode(File('assets/road_signs/index.json').readAsStringSync()),
      );
      for (final path in index.values) {
        final codec = await ui.instantiateImageCodec(
          File(path).readAsBytesSync(),
        );
        final frame = await codec.getNextFrame();
        expect(frame.image.width, greaterThanOrEqualTo(250));
        frame.image.dispose();
        codec.dispose();
      }
      for (final lang in ['en', 'ru', 'uk', 'es']) {
        final counts = {'A': 0, 'B': 0, 'C': 0};
        for (final sign in signs) {
          expect(index.containsKey(sign.imageUrl), isTrue);
          if (sign.upperImageUrl != null) {
            expect(index.containsKey(sign.upperImageUrl), isTrue);
          }
          final quiz = sign.quiz[lang]!;
          expect(quiz.options.values.toSet(), hasLength(3));
          expect(sign.optionIds.values.toSet(), {'A', 'B', 'C'});
          expect(sign.displayLetter('A'), quiz.correctAnswer);
          counts.update(quiz.correctAnswer, (v) => v + 1);
        }
        expect(counts.values, everyElement(inInclusiveRange(28, 29)));
      }
    },
  );
  test(
    'Legacy selections keep their meaning and repeated confirmation cannot change a score',
    () async {
      SharedPreferences.setMockInitialValues({
        'road_sign_answers': jsonEncode({
          signs.first.id: {'en': 'A'},
        }),
      });
      final prefs = await SharedPreferences.getInstance();
      final bloc = RoadSignBloc(prefs, signs.take(2).toList());
      addTearDown(bloc.close);
      Future<void> send(AbstractRoadSignEvent event) async {
        final next = bloc.stream.first;
        bloc.add(event);
        await next;
      }

      await send(LoadSavedAnswersEvent());
      expect(bloc.state.correct('en'), 1);
      await send(NextSignEvent(signs.first.id, 'en'));
      final sign = signs[1];
      final right = sign.quiz['en']!.correctAnswer;
      final wrong = sign.displayLetter('B')!;
      await send(SelectSignOption(sign.id, 'en', wrong));
      expect(bloc.state.answered('en'), 1);
      await send(
        AnswerRoadSignQuestionEvent(
          signId: sign.id,
          language: 'en',
          selectedOption: wrong,
        ),
      );
      bloc.add(
        AnswerRoadSignQuestionEvent(
          signId: sign.id,
          language: 'en',
          selectedOption: right,
        ),
      );
      await send(NextSignEvent(sign.id, 'en'));
      expect(bloc.state.completed, isTrue);
      expect(bloc.state.correct('en'), 1);
      expect(bloc.state.answered('en'), 2);
      expect(
        jsonDecode(prefs.getString('road_sign_answers')!)[sign.id]['en'],
        'B',
      );
    },
  );
}
