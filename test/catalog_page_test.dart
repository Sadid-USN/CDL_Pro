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
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(compact ? 2 : 1)),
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
          progress: QuestionsReady(50, ids, 16),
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
