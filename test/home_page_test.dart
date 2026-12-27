import 'package:flutter/services.dart';
import 'package:cdl_pro/presentation/pages/home/main_tab.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/generated/codegen_loader.g.dart';
import 'package:cdl_pro/presentation/pages/home/home_page.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/widgets/app_bottom_navigation_bar.dart';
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
  for (final locale in CodegenLoader.mapLocales.keys) {
    for (final compact in [false, true]) {
      testWidgets('Home $locale, compact and large text: $compact', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize =
            compact ? const Size(320, 568) : const Size(390, 844);
        addTearDown(tester.view.reset);
        var pulses = 0;
        final messenger = tester.binding.defaultBinaryMessenger;
        messenger.setMockMethodCallHandler(
          const MethodChannel('cdl_pro/haptics'),
          (_) async => true,
        );
        messenger.setMockMethodCallHandler(const MethodChannel('vibration'), (
          call,
        ) async {
          if (call.method == 'vibrate') pulses++;
          return true;
        });
        final opened = <AppDataType>[];
        final tabs = <int>[];
        final language = Locale(locale);
        final strings = CodegenLoader.mapLocales[locale]!;
        await tester.pumpWidget(
          EasyLocalization(
            supportedLocales: [language],
            startLocale: language,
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
                      extensions: [
                        compact ? StudyTheme.light : StudyTheme.dark,
                      ],
                    ),
                    home: MediaQuery(
                      data: MediaQuery.of(context).copyWith(
                        textScaler: TextScaler.linear(compact ? 2 : 1),
                      ),
                      child: Scaffold(
                        body: HomeContent(
                          onProfile: () => tabs.add(MainTab.profile.index),
                          onOpen: opened.add,
                        ),
                        bottomNavigationBar: AppBottomNavigationBar(
                          activeTab: MainTab.home,
                          onTab: (tab) => tabs.add(tab.index),
                        ),
                      ),
                    ),
                  ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('CDL PRO'), findsOneWidget);
        expect(pulses, 0);
        await tester.tap(
          find.text((strings['homePractice'] as String).toUpperCase()),
        );
        await tester.pumpAndSettle();
        expect(opened.removeLast(), AppDataType.cdlTests);
        expect(pulses, 1);
        await tester.tap(find.bySemanticsLabel(strings['profile'] as String));
        for (final key in [
          'homeStart',
          'cdlTests',
          'preTripInspection',
          'roadSigns',
        ]) {
          final target = find.text(strings[key] as String);
          await tester.scrollUntilVisible(target, 100);
          await tester.pumpAndSettle();
          await tester.tap(target);
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text(strings['tests'] as String));
        await tester.tap(find.text(strings['settings'] as String));
        await tester.pumpAndSettle();
        expect(pulses, 8);
        expect(opened, [
          AppDataType.cdlTests,
          AppDataType.cdlTests,
          AppDataType.tripInseption,
          AppDataType.roadSign,
        ]);
        expect(tabs, [
          MainTab.profile.index,
          MainTab.tests.index,
          MainTab.settings.index,
        ]);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
