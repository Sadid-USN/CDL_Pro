import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/codegen_loader.g.dart';
import 'package:cdl_pro/presentation/blocs/onboarding/onboarding.dart';
import 'package:cdl_pro/presentation/pages/home/launch_intro.dart';
import 'package:cdl_pro/presentation/pages/home/onbording_page.dart';
import 'package:cdl_pro/presentation/pages/home/truck_scene.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });
  for (final reduced in [true, false]) {
    testWidgets('Launch plays once, reduced motion: $reduced', (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(disableAnimations: reduced),
          child: const LaunchIntro(child: SizedBox.expand()),
        ),
      );
      expect(find.byType(TruckScene), reduced ? findsNothing : findsOneWidget);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 900));
      await tester.pumpAndSettle();
      expect(find.byType(TruckScene), findsNothing);
    });
  }
  for (final entry in CodegenLoader.mapLocales.entries) {
    testWidgets('Onboarding through completion in ${entry.key}', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final cubit = OnboardingCubit(prefs: prefs)..checkOnboarding();
      addTearDown(cubit.close);
      final language = Locale(entry.key);
      final compact = entry.key != 'en';
      await tester.pumpWidget(
        BlocProvider.value(
          value: cubit,
          child: EasyLocalization(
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
                        disableAnimations: compact,
                      ),
                      child: const OnBoardingPage(),
                    ),
                  ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (final key in ['welcomeTitle', 'startTitle', 'registerTitle']) {
        expect(find.text(entry.value[key]), findsOneWidget);
        await tester.tap(find.byType(StudyPrimaryButton));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
      expect(cubit.state, isA<OnboardingCompleted>());
      expect(prefs.getBool('onboarding_done'), isTrue);
    });
  }
}
