import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/codegen_loader.g.dart';
import 'package:cdl_pro/presentation/pages/home/home_card_shine.dart';
import 'package:cdl_pro/presentation/pages/home/home_page.dart';
import 'package:cdl_pro/presentation/pages/home/main_tab.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/widgets/app_bottom_navigation_bar.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rive/rive.dart' as rive;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  Widget app(Widget child, {bool reduced = false}) => EasyLocalization(
    supportedLocales: const [Locale('en')],
    path: 'assets/translations',
    assetLoader: const CodegenLoader(),
    child: Builder(
      builder:
          (context) => MaterialApp(
            locale: context.locale,
            localizationsDelegates: context.localizationDelegates,
            supportedLocales: context.supportedLocales,
            theme: ThemeData(extensions: const [StudyTheme.dark]),
            home: MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: reduced),
              child: Scaffold(body: child),
            ),
          ),
    ),
  );

  testWidgets('Three cards share a single sweep per launch', (tester) async {
    tester.view.physicalSize = const Size(390, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    Widget home() => app(HomeContent(onProfile: () {}, onOpen: (_) {}));
    final cards = find.byType(HomeCardShine);
    await tester.pumpWidget(home());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 750));
    expect(cards, findsNWidgets(3));
    for (final card in tester.widgetList<HomeCardShine>(cards)) {
      expect(card.animation.value, inExclusiveRange(0, 1));
    }
    await tester.pumpAndSettle();
    expect(tester.widget<HomeCardShine>(cards.first).animation.value, 1);
    await tester.pumpWidget(app(const SizedBox()));
    await tester.pumpWidget(home());
    await tester.pump(const Duration(milliseconds: 750));
    expect(tester.widget<HomeCardShine>(cards.first).animation.value, 0);
  });

  testWidgets(
    'Rive animates the selected tab once and respects reduced motion',
    (tester) async {
      await tester.runAsync(() async {
        expect(
          await rive.RiveNative.init(),
          isNot(isA<rive.RiveNativeInitFailed>()),
        );
      });
      expect(rive.RiveNative.isInitialized, isTrue);
      final motion = find.byType(rive.RiveProceduralRenderingWidget);
      Widget bar(MainTab tab, {bool reduced = false}) => app(
        AppBottomNavigationBar(activeTab: tab, onTab: (_) {}),
        reduced: reduced,
      );
      for (final tab in [MainTab.home, MainTab.tests, MainTab.settings]) {
        await tester.pumpWidget(bar(tab));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 200));
        expect(motion, findsOneWidget);
        await tester.pumpAndSettle();
        expect(motion, findsNothing);
        expect(find.byType(StudyIcon), findsNWidgets(3));
      }
      await tester.pumpWidget(bar(MainTab.tests));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpWidget(bar(MainTab.home, reduced: true));
      expect(motion, findsNothing);
      await tester.pumpAndSettle();
    },
  );
}
