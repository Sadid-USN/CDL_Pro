import 'package:cdl_pro/core/extensions/my_product_extension.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/category_labels.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/widgets/premium_badge.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/domain/models/road_sign_model.dart';
import 'package:cdl_pro/presentation/blocs/road_sign_bloc/road_sign.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/views/road_sign_view.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/widgets/road_sign_catalog.dart';
import 'dart:async';
import 'package:cdl_pro/presentation/blocs/purchase/purchase.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/widgets/premium_bottom_sheet.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/widgets/quiz_listen_button.dart';
import 'package:cdl_pro/presentation/blocs/inspection_cubit.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/views/pre_trip_inspection_view.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/widgets/quiz_outcome.dart';
import 'package:cdl_pro/core/utils/show_confirmation_dialog.dart';
import 'package:flutter/services.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/widgets/quiz_content.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/widgets/next_back_buttons.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:cdl_pro/core/utils/user_holder.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/presentation/blocs/chapter_progress_cubit.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/widgets/chapter_list.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:convert';
import 'dart:io';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/presentation/blocs/question_list_cubit.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/widgets/question_grid.dart';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/core/extensions/chapters_extentions.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/data/impl/study_catalog_repository.dart';
import 'package:cdl_pro/generated/codegen_loader.g.dart';
import 'package:cdl_pro/presentation/blocs/test_catalog_cubit.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/views/cdl_tests_view.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/widgets/test_category_card.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _QuizStorage extends Fake implements QuizProgressRepository {
  @override
  Future<QuizProgress?> load(QuizKey key) async => null;
  @override
  Future<void> save(QuizKey key, QuizProgress value) async {}
  @override
  Future<void> clear(QuizKey key, {required bool remote}) async {}
}

class _Store extends Cubit<PurchaseState> implements PurchaseBloc {
  _Store() : super(const PurchaseInitial());
  final requests = <PurchaseEvent>[];
  @override
  void add(PurchaseEvent event) {
    requests.add(event);
    emit(const PremiumLoading());
  }

  @override
  List<MyProduct> get offeredPlans => MyProductExtension.playPlans;
  @override
  Future<Map<String, String>> loadPrices() async => const {
    'one_month_subscription': '12,99 €',
  };
  void finish() => emit(const PurchaseInitial());
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });
  final actions = <Object>[];
  setUp(actions.clear);
  Future<void> showCatalog(
    WidgetTester tester,
    String lang,
    CatalogState state, {
    bool compact = false,
    bool reduced = false,
    Size? size,
    Widget? content,
  }) async {
    final locale = Locale(lang);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize =
        size ?? (compact ? const Size(320, 568) : const Size(390, 844));
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: [locale],
        startLocale: locale,
        saveLocale: false,
        path: 'assets/translations',
        assetLoader: const CodegenLoader(),
        child: Builder(
          builder:
              (context) => MaterialApp(
                locale: context.locale,
                localizationsDelegates: context.localizationDelegates,
                supportedLocales: context.supportedLocales,
                theme: ThemeData(
                  extensions: [compact ? StudyTheme.light : StudyTheme.dark],
                ),
                home: MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    disableAnimations: reduced,
                    textScaler: TextScaler.linear(compact ? 2 : 1),
                  ),
                  child: Scaffold(
                    body:
                        content ??
                        CDLTestsView(
                          state: state,
                          guest: compact,
                          onProfile: () => actions.add(1),
                          onCategory: (key, model) => actions.add(key),
                          onRetry: () => actions.add('retry'),
                          onBack: () => actions.add('back'),
                        ),
                  ),
                ),
              ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
  }

  for (final lang in CodegenLoader.mapLocales.keys) {
    final strings = CodegenLoader.mapLocales[lang]!;
    final suffix = lang == 'en' ? '' : '_$lang';
    final file = lang == 'en' ? 'tests_data' : 'tests$suffix';
    final model =
        StudyCatalogRepository.decodeTests([
          jsonDecode(
            File('assets/DB/tests$suffix/$file.json').readAsStringSync(),
          ),
        ])!;
    testWidgets('Road training selection, confirmation and results in $lang', (
      tester,
    ) async {
      final source =
          StudyCatalogRepository.decodeSigns([
            jsonDecode(
              File('assets/DB/road_signs/road_signs.json').readAsStringSync(),
            ),
          ]).first;
      final sign = RoadSignModel(
        id: source.id,
        quiz: source.quiz,
        imageUrl: '',
        optionIds: source.optionIds,
      );
      final quiz = sign.quiz[lang]!;
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('road_sign_answers');
      await prefs.setBool('road_sign_mode', true);
      final bloc = RoadSignBloc(prefs, []);
      addTearDown(bloc.close);
      await showCatalog(
        tester,
        lang,
        CatalogReady((model: model, cached: false)),
        compact: lang != 'en',
        content: BlocProvider.value(
          value: bloc,
          child: RoadSignContent(signs: [sign], cached: false, onBack: () {}),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(String text) async {
        final target = find.text(text);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap(quiz.options[quiz.correctAnswer]!);
      expect(bloc.state.userAnswers, isEmpty);
      await tap(strings['confirmAnswer']);
      expect(find.text(quiz.explanation), findsOneWidget);
      await tap(strings['completeTheTest']);
      expect(find.text(strings['quizResult']), findsOneWidget);
      await tap(strings['listOfSigns']);
      expect(find.byType(RoadSignCatalog), findsOneWidget);
      await prefs.remove('road_sign_answers');
    });
    testWidgets('Road signs search, detail and back in $lang', (tester) async {
      final signs = StudyCatalogRepository.decodeSigns([
        jsonDecode(
          File('assets/DB/road_signs/road_signs.json').readAsStringSync(),
        ),
      ]);
      expect(signs, hasLength(85));
      final bloc = RoadSignBloc(await SharedPreferences.getInstance(), []);
      addTearDown(bloc.close);
      await showCatalog(
        tester,
        lang,
        CatalogReady((model: model, cached: false)),
        compact: lang != 'en',
        content: BlocProvider.value(
          value: bloc,
          child: RoadSignContent(
            signs: [
              for (final sign in signs)
                RoadSignModel(id: sign.id, quiz: sign.quiz, imageUrl: ''),
            ],
            cached: false,
            onBack: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      final input = find.byType(TextField);
      await tester.enterText(input, 'xyz1234');
      await tester.pumpAndSettle();
      expect(find.text(strings['noSigns']), findsOneWidget);
      await tester.enterText(input, 'stop');
      await tester.pumpAndSettle();
      final name = find.text(signs.first.quiz[lang]!.signName).first;
      await tester.scrollUntilVisible(
        find.text(signs.first.quiz[lang]!.signName),
        100,
        scrollable:
            find
                .descendant(
                  of: find.byType(CustomScrollView),
                  matching: find.byType(Scrollable),
                )
                .first,
      );
      await tester.pumpAndSettle();
      await tester.tap(name);
      await tester.pumpAndSettle();
      expect(find.byType(RoadSignDetail), findsOneWidget);
      expect(find.text(signs.first.quiz[lang]!.explanation), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<RoadSignCatalog>(find.byType(RoadSignCatalog))
            .search
            .text,
        'stop',
      );
      expect(tester.takeException(), isNull);
    });
    testWidgets('Premium plan selection and restore in $lang', (tester) async {
      final store = _Store();
      addTearDown(store.close);
      await showCatalog(
        tester,
        lang,
        CatalogReady((model: model, cached: false)),
        compact: lang != 'en',
        reduced: lang != 'en',
        content: BlocProvider<PurchaseBloc>.value(
          value: store,
          child: const PremiumBottomSheet(),
        ),
      );
      await tester.pump(const Duration(seconds: 3));
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.pump();
        await tester.tap(target);
        await tester.pump();
      }

      expect(find.byType(PremiumBadge), findsOneWidget);
      expect(
        find.text(
          (strings['premiumCategories'] as String).replaceFirst('{}', '6'),
        ),
        findsOneWidget,
      );
      for (final (label, _) in categoryLabels.values) {
        expect(find.text(strings[label]), findsOneWidget);
      }
      for (final plan in MyProduct.values) {
        expect(
          find.text(strings[plan.titleKey]),
          MyProductExtension.playPlans.contains(plan)
              ? findsOneWidget
              : findsNothing,
        );
      }
      expect(find.text(strings['bestValueBadge']), findsOneWidget);
      expect(find.text('12,99 €'), findsOneWidget);
      await tap(find.text(strings['mostPopularBadge']));
      expect(store.requests, isEmpty);
      await tap(find.byType(StudyPrimaryButton));
      expect(
        (store.requests.single as BuySubscriptionProduct).productId,
        'one_month_subscription',
      );
      expect(find.byType(CdlProLoader), findsOneWidget);
      store.finish();
      await tester.pump();
      await tap(find.text(strings['restorePurchases']));
      expect(store.requests.last, isA<RestorePurchase>());
      expect(tester.takeException(), isNull);
    });
    testWidgets('Inspection sections at double text size $lang', (
      tester,
    ) async {
      final chapters = StudyCatalogRepository.decodeInspection([
        jsonDecode(
          File(
            'assets/DB/trip_inspection/pre_trip_inspection.json',
          ).readAsStringSync(),
        ),
      ]);
      final cubit = InspectionCubit(
        () => Stream.value((chapters: chapters, cached: false)),
        fallback: () async => chapters,
      )..open();
      addTearDown(cubit.close);
      await showCatalog(
        tester,
        lang,
        CatalogReady((model: model, cached: false)),
        compact: true,
        reduced: true,
        content: BlocProvider.value(
          value: cubit,
          child: BlocBuilder<InspectionCubit, InspectionState>(
            builder:
                (_, s) => PreTripInspectionView(state: s, onBack: cubit.back),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final last = find.byKey(const ValueKey('inspection-3'));
      await tester.scrollUntilVisible(last, 300);
      await tester.pumpAndSettle();
      await tester.tapAt(tester.getRect(last).topLeft + const Offset(40, 36));
      await tester.pumpAndSettle();
      expect(cubit.state.selected?.chapterId, 3);
      final step = chapters.last.steps.first;
      final card = find.byKey(const ValueKey('inspection-step-1'));
      expect(find.text(step.pronunciation), findsNothing);
      await tester.ensureVisible(card);
      await tester.pumpAndSettle();
      await tester.tap(card);
      await tester.pumpAndSettle();
      expect(find.text(step.en), findsOneWidget);
      final listen = strings['airListen'] as String;
      for (final speed in ['1×', '0.85×', '0.7×', '0.5×']) {
        final button = find.text(speed);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
      }
      expect(find.text('1×'), findsOneWidget);
      expect(find.text(lang == 'en' ? listen : '$listen · EN'), findsOneWidget);
      if (lang != 'en') {
        expect(find.text('$listen · ${lang.toUpperCase()}'), findsOneWidget);
      }
      expect(find.text(step.pronunciation), findsOneWidget);
      await tester.tap(find.bySemanticsLabel(strings['next'] as String));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('inspection-step-5')), findsOneWidget);
      await tester.tap(
        find.bySemanticsLabel(strings['previous'] as String).last,
      );
      await tester.pumpAndSettle();
      expect(find.text(step.pronunciation), findsOneWidget);

      final sections = find.text(strings['inspectionSections'] as String);
      await tester.ensureVisible(sections);
      await tester.pumpAndSettle();
      await tester.tap(sections);
      await tester.pumpAndSettle();
      expect(cubit.state.view, InspectionView.sections);
      cubit.select(1);
      await tester.pumpAndSettle();
      for (final (i, air) in chapters.first.steps.indexed) {
        expect(find.text(air.en), findsOneWidget);
        if (i == 0 && lang != 'en') {
          for (final key in ['airTranslation', 'airEnglish']) {
            final change = find.text(strings[key] as String);
            await tester.ensureVisible(change);
            await tester.pumpAndSettle();
            await tester.tap(change);
            await tester.pumpAndSettle();
            if (key == 'airTranslation') {
              expect(find.text(air.toJson()[lang]), findsOneWidget);
            }
          }
        }
        await tester.tap(
          find.text(strings[i == 7 ? 'inspectionNext' : 'next'] as String),
        );
        await tester.pumpAndSettle();
      }
      expect(cubit.state.selected?.chapterId, 2);
      expect(tester.takeException(), isNull);
    });
    for (final pass in [true, false]) {
      testWidgets('Result and mistake review $lang pass=$pass', (tester) async {
        final block =
            QuizBlock.forChapter(model.chapters.generalKnowledge).first;
        final bloc = CDLTestsBloc(_QuizStorage(), UserHolder());
        addTearDown(bloc.close);
        final questions = block.questions.take(10).toList();
        bloc.add(LoadQuizEvent(questions, subcategory: 'general_knowledge'));
        await tester.pump();
        for (var i = 0; i < questions.length; i++) {
          final q = questions[i];
          final wrong = i == 1 || (!pass && i == 4);
          bloc.add(
            AnswerQuestionEvent(
              q.question,
              wrong
                  ? q.options.keys.firstWhere((k) => k != q.correctOption)
                  : q.correctOption,
            ),
          );
          await tester.pump();
          bloc.add(const NextQuestionsEvent());
          await tester.pump();
        }
        await showCatalog(
          tester,
          lang,
          CatalogReady((model: model, cached: false)),
          compact: !pass,
          content: BlocProvider.value(
            value: bloc,
            child: BlocBuilder<CDLTestsBloc, AbstractCDLTestsState>(
              builder: (_, state) {
                final loaded = state as QuizLoadedState;
                if (!loaded.quizCompleted) return const SizedBox.shrink();
                return QuizOutcome(
                  state: loaded,
                  subtitle: strings['generalKnowledge'],
                  onClose: () {},
                  onBack: () {},
                  elapsed: const Duration(seconds: 65),
                );
              },
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text(pass ? '90%' : '80%'), findsOneWidget);
        expect(find.text('01:05'), findsOneWidget);
        expect(
          find.text(
            (strings[pass ? 'quizPassed' : 'quizFailed'] as String)
                .toUpperCase(),
          ),
          findsOneWidget,
        );
        Future<void> tapKey(String key) async {
          final button = find.text(strings[key]);
          await tester.scrollUntilVisible(
            button,
            320,
            scrollable: find.byType(Scrollable).last,
          );
          await tester.pumpAndSettle();
          await tester.tap(button);
          await tester.pumpAndSettle();
        }

        await tapKey('quizReview');
        expect(find.text(questions[1].question), findsOneWidget);
        expect(find.text(strings['quizMyAnswer']), findsOneWidget);
        expect(find.text(strings['quizRightAnswer']), findsOneWidget);
        if (!pass) {
          await tapKey('quizNextMistake');
          expect(find.text(questions[4].question), findsOneWidget);
        }
        await tapKey('quizBackResult');
        await tapKey('quizRepeat');
        expect(find.byType(ExitConfirmationDialog), findsOneWidget);
        await tapKey('cancel');
        expect((bloc.state as QuizLoadedState).quizCompleted, isTrue);
        await tapKey('quizRepeat');
        await tapKey('startAgain');
        expect((bloc.state as QuizLoadedState).userAnswers, isEmpty);
        expect(tester.takeException(), isNull);
      });
    }
    testWidgets('Quiz selection and feedback with large text in $lang', (
      tester,
    ) async {
      final block = QuizBlock.forChapter(model.chapters.generalKnowledge).first;
      final question = block.questions.first;
      final bloc = CDLTestsBloc(_QuizStorage(), UserHolder());
      addTearDown(bloc.close);
      bloc.add(
        LoadQuizEvent(
          block.questions,
          subcategory: 'general_knowledge',
          initialLanguage: lang,
        ),
      );
      await showCatalog(
        tester,
        lang,
        CatalogReady((model: model, cached: false)),
        compact: true,
        reduced: true,
        content: BlocProvider.value(
          value: bloc,
          child: BlocBuilder<CDLTestsBloc, AbstractCDLTestsState>(
            builder: (_, state) {
              if (state is! QuizLoadedState) return const SizedBox.shrink();
              return QuizContent(
                title: strings['generalKnowledge'],
                blockLabel: strings['practiceMode'],
                state: state,
                onExit: () {},
                actions: NextBackButtons(state: state),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<StudyPrimaryButton>(find.byType(StudyPrimaryButton))
            .onTap,
        isNull,
      );
      final spoken = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('cdl_pro/inspection_speech'),
        (call) async {
          if (call.method == 'speak') {
            expect(call.arguments['language'], startsWith('$lang-'));
            spoken.add(call.arguments['text'] as String);
          }
          return true;
        },
      );
      final speakers = find.byType(QuizListenButton);
      final keys = question.options.keys.toList()..sort();
      expect(speakers, findsNWidgets(keys.length + 1));
      for (var i = 0; i <= keys.length; i++) {
        await tester.ensureVisible(speakers.at(i));
        await tester.pumpAndSettle();
        await tester.tap(speakers.at(i));
        await tester.pumpAndSettle();
      }
      expect(spoken, [
        question.question,
        for (final k in keys) question.options[k],
      ]);
      expect((bloc.state as QuizLoadedState).pendingOption, isNull);
      final reading = Completer<bool>();
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('cdl_pro/inspection_speech'),
        (call) async {
          if (call.method == 'speak') return reading.future;
          if (call.method == 'stop') reading.complete(false);
          return true;
        },
      );
      await tester.tap(speakers.last);
      await tester.pumpAndSettle();
      expect(reading.isCompleted, isFalse);
      final sounds = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('cdl_pro/quiz_audio'),
        (call) async {
          sounds.add(call.arguments as String);
          return null;
        },
      );
      final wrong = question.options.keys.firstWhere(
        (k) => k != question.correctOption,
      );
      for (final text in [
        question.options[question.correctOption]!,
        question.options[wrong]!,
        strings['confirmAnswer'] as String,
      ]) {
        final target = find.text(text);
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
        if (text != strings['confirmAnswer']) {
          final card = tester.widget<StudyAction>(
            find.ancestor(of: target, matching: find.byType(StudyAction)),
          );
          expect(
            card.decoration!.border!.top.color,
            StudyTheme.light.selection,
          );
          expect(sounds, isEmpty);
        }
      }
      expect(reading.isCompleted, isTrue);
      expect(sounds, ['incorrect']);
      expect(find.text(strings['answerIncorrect']), findsOneWidget);
      expect((bloc.state as QuizLoadedState).score.mistakes, [question]);
      expect(tester.takeException(), isNull);
    });
    if (lang == 'en') {
      testWidgets(
        'Question numbers use block offsets and preserve the first gap',
        (tester) async {
          final block =
              QuizBlock.forChapter(model.chapters.generalKnowledge)[1];
          await showCatalog(
            tester,
            lang,
            CatalogReady((model: model, cached: false)),
            content: QuestionGrid(
              block: block,
              title: strings['generalKnowledge'],
              progress: QuestionsReady(
                50,
                {block.questions[0].id: true, block.questions[2].id: false},
                1,
                opened: {block.questions[1].id},
              ),
              onOpen: actions.add,
            ),
          );
          await tester.pumpAndSettle();
          expect(find.text('4%'), findsOneWidget);
          Color? numberColor(String number) =>
              tester.widget<Text>(find.text(number)).style?.color;
          expect(numberColor('51'), StudyTheme.dark.success);
          expect(numberColor('52'), StudyTheme.dark.muted);
          expect(numberColor('53'), StudyTheme.dark.error);
          expect(numberColor('54'), StudyTheme.dark.accent);
          expect(find.text('Free'), findsNothing);
          await tester.tap(find.text('53'));
          await tester.tap(find.text('Continue from question 52'));
          expect(actions, [2, 1]);
        },
      );
      testWidgets('Completed block offers review from the first question', (
        tester,
      ) async {
        final block =
            QuizBlock.forChapter(model.chapters.generalKnowledge).first;
        await showCatalog(
          tester,
          lang,
          CatalogReady((model: model, cached: false)),
          content: QuestionGrid(
            block: block,
            title: strings['generalKnowledge'],
            progress: QuestionsReady(50, {
              for (final q in block.questions) q.id: true,
            }, null),
            onOpen: actions.add,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('100%'), findsOneWidget);
        await tester.tap(find.text(strings['reviewBlock']));
        expect(actions, [0]);
      });
      for (final reduced in [true, false]) {
        testWidgets('Category press respects reduced motion = $reduced', (
          tester,
        ) async {
          await showCatalog(
            tester,
            lang,
            CatalogReady((model: model, cached: false)),
            reduced: reduced,
          );
          await tester.pumpAndSettle();
          final first = find.byKey(const ValueKey('general_knowledge'));
          final scale = find.descendant(
            of: first,
            matching: find.byType(AnimatedScale),
          );
          final gesture = await tester.startGesture(tester.getCenter(first));
          await tester.pump(const Duration(milliseconds: 180));
          await tester.pump();
          if (reduced) {
            expect(scale, findsNothing);
          } else {
            expect(tester.widget<AnimatedScale>(scale).scale, .98);
          }
          await gesture.up();
          await tester.pumpAndSettle();
          expect(actions, ['general_knowledge']);
          if (!reduced) expect(tester.widget<AnimatedScale>(scale).scale, 1);
        });
      }
    }
    testWidgets(
      'Cached catalog offers retry without leaving the grid in $lang',
      (tester) async {
        await showCatalog(
          tester,
          lang,
          CatalogReady((model: model, cached: true)),
        );
        await tester.pumpAndSettle();
        final refresh = find.bySemanticsLabel(strings['catalogRetry']);
        await tester.ensureVisible(refresh);
        await tester.pumpAndSettle();
        await tester.tap(refresh);
        expect(actions, ['retry']);
        expect(find.byType(TestCategoryCard), findsNWidgets(6));
      },
    );
    testWidgets(
      'Chapter list in $lang with large text still opens the free block',
      (tester) async {
        final blocks = QuizBlock.forChapter(model.chapters.hazMat);
        await showCatalog(
          tester,
          lang,
          CatalogReady((model: model, cached: false)),
          compact: true,
          content: BlocProvider(
            create:
                (_) => ChapterProgressCubit(
                  blocks: blocks,
                  category: 'hazMat',
                  language: lang,
                  uid: null,
                  repository: null,
                ),
            child: ChapterList(
              title: strings['hazMat'],
              category: 'hazMat',
              blocks: blocks,
              premium: false,
              checking: false,
              onBack: () {},
              onOpen: actions.add,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('0 / 60'), findsOneWidget);
        final button = find.text(strings['start']);
        await tester.scrollUntilVisible(button, 140, maxScrolls: 35);
        await tester.pumpAndSettle();
        await tester.tap(button);
        expect(actions, [0]);
        expect(tester.takeException(), isNull);
      },
    );
    testWidgets('Question grid in $lang at large text scale resumes at 17', (
      tester,
    ) async {
      final block = QuizBlock.forChapter(model.chapters.generalKnowledge).first;
      final ids = block.questions.take(16).map((q) => q.id).toSet();
      await showCatalog(
        tester,
        lang,
        CatalogReady((model: model, cached: false)),
        compact: true,
        content: QuestionGrid(
          block: block,
          title: strings['generalKnowledge'],
          progress: QuestionsReady(50, {for (final id in ids) id: true}, 16),
          onOpen: actions.add,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('32%'), findsOneWidget);
      final resume = find.text(
        (strings['resumeQuestion'] as String).replaceFirst('{}', '17'),
      );
      await tester.scrollUntilVisible(resume, 350, maxScrolls: 40);
      await tester.pumpAndSettle();
      await tester.tap(resume);
      expect(actions, [16]);
      expect(tester.takeException(), isNull);
    });
    testWidgets('Roadmap grid at 336 logical pixels in $lang', (tester) async {
      await showCatalog(
        tester,
        lang,
        CatalogReady((model: model, cached: false)),
        size: const Size(336, 650),
      );
      await tester.pumpAndSettle();
      final cards = find.byType(TestCategoryCard);
      for (int i = 0; i < 6; i += 2) {
        final left = tester.getRect(cards.at(i));
        final right = tester.getRect(cards.at(i + 1));
        expect(left.top, right.top);
        expect(left.bottom, right.bottom);
        expect(left.right, lessThan(right.left));
      }
      if (lang == 'ru') {
        expect(
          tester.getTopLeft(find.text('Air Brakes')).dy,
          tester.getTopLeft(find.text('Tanker')).dy,
        );
      }
      expect(tester.takeException(), isNull);
    });
    for (final compact in [false, true]) {
      testWidgets(
        'Catalog $lang compact=$compact displays all six categories and opens correct IDs',
        (tester) async {
          await showCatalog(
            tester,
            lang,
            CatalogReady((model: model, cached: compact)),
            compact: compact,
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
          expect(find.byType(TestCategoryCard), findsNWidgets(6));
          expect(find.text('General Knowledge'), findsOneWidget);
          expect(find.text('60'), findsOneWidget);
          expect(
            find.text(
              (strings['catalogFree'] as String).replaceFirst('{}', '30'),
            ),
            findsOneWidget,
          );
          expect(
            find.text(strings['catalogCached']),
            compact ? findsOneWidget : findsNothing,
          );
          expect(
            find.text(strings['catalogGuest']),
            compact ? findsOneWidget : findsNothing,
          );
          if (compact) {
            await tester.tap(find.text(strings['signIn']));
            expect(actions.removeLast(), 1);
          }
          final keys = model.chapters.toMap().keys;
          for (final key in keys) {
            final target = find.byKey(ValueKey(key));
            await Scrollable.ensureVisible(
              tester.element(target),
              alignment: 0.5,
            );
            await tester.pumpAndSettle();
            await tester.tap(target);
            await tester.pumpAndSettle();
          }
          await tester.tap(find.bySemanticsLabel(strings['profile']));
          expect(actions, [...keys, 1]);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
  for (final entry
      in <String, CatalogState>{
        'catalogEmpty': const CatalogReady((model: null, cached: false)),
        'catalogNoCache': const CatalogReady((model: null, cached: true)),
        'catalogError': const CatalogFailed(),
      }.entries) {
    testWidgets('Displays ${entry.key} and retries', (tester) async {
      await showCatalog(tester, 'en', entry.value);
      await tester.pumpAndSettle();
      final strings = CodegenLoader.mapLocales['en']!;
      expect(find.text(strings[entry.key]), findsOneWidget);
      await tester.tap(find.text(strings['catalogRetry']));
      expect(actions, ['retry']);
    });
  }
  testWidgets('Loading keeps back navigation available', (tester) async {
    await showCatalog(tester, 'en', const CatalogLoading());
    expect(find.byType(CdlProLoader), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Back'));
    expect(actions, ['back']);
  });
}
