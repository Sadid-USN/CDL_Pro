import 'dart:convert';
import 'dart:io';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_card.dart';
import 'package:cdl_pro/domain/models/road_sign_model.dart';
import 'package:cdl_pro/generated/codegen_loader.g.dart';
import 'package:cdl_pro/presentation/blocs/road_sign_bloc/road_sign.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/widgets/road_sign_quiz_card.dart';
import 'package:cdl_pro/presentation/pages/settings/widgets/custom_action_button.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });
  var pulses = 0;
  setUp(() {
    pulses = 0;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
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
  });

  testWidgets(
    'Card taps pulse once, disabled cards and scrolling stay silent',
    (tester) async {
      var actions = 0;
      await tester.pumpWidget(
        ScreenUtilInit(
          builder:
              (_, __) => MaterialApp(
                theme: ThemeData(extensions: const [StudyTheme.dark]),
                home: Scaffold(
                  body: ListView(
                    children: [
                      StudyCard(title: 'Active', onTap: () => actions++),
                      const StudyCard(title: 'Disabled', onTap: null),
                      CustomActionButton(
                        text: 'Setting',
                        onTap: () => actions++,
                      ),
                      const SizedBox(height: 1200),
                    ],
                  ),
                ),
              ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Disabled'));
      await tester.pumpAndSettle();
      expect(pulses, 0);
      for (final label in ['Active', 'Setting']) {
        await tester.tap(find.text(label));
        await tester.pumpAndSettle();
        expect(pulses, actions);
      }
      expect(actions, 2);
      await tester.drag(find.text('Active'), const Offset(0, -150));
      await tester.pumpAndSettle();
      expect(pulses, 2);
    },
  );

  testWidgets('Road sign cancel keeps answers, confirm resets once', (
    tester,
  ) async {
    final strings = CodegenLoader.mapLocales['en']!;
    final data =
        jsonDecode(
          File('assets/DB/road_signs/road_signs.json').readAsStringSync(),
        )['signs']['0'];
    final sign = RoadSignModel.fromJson('0', data..remove('imageUrl'));
    var resets = 0;
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('en')],
        startLocale: const Locale('en'),
        saveLocale: false,
        path: 'assets/translations',
        assetLoader: const CodegenLoader(),
        child: ScreenUtilInit(
          builder:
              (context, _) => MaterialApp(
                locale: context.locale,
                localizationsDelegates: context.localizationDelegates,
                supportedLocales: context.supportedLocales,
                theme: ThemeData(extensions: [StudyTheme.dark]),
                home: Scaffold(
                  body: RoadSignQuizCard(
                    onPressed: () => resets++,
                    state: RoadSignState(signs: [sign]),
                    sign: sign,
                    quiz: sign.quiz['en']!,
                    userAnswer: null,
                    isAnswered: false,
                    language: 'en',
                  ),
                ),
              ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (final choice in ['cancel', 'confirm']) {
      await tester.tap(find.text(strings['reset']));
      await tester.pumpAndSettle();
      await tester.tap(find.text(strings[choice]));
      await tester.pumpAndSettle();
      expect(resets, choice == 'cancel' ? 0 : 1);
      expect(pulses, choice == 'cancel' ? 2 : 4);
    }
  });
}
