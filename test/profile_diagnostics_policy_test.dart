import 'dart:convert';
import 'dart:io';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/data/impl/policy_repository.dart';
import 'package:cdl_pro/generated/codegen_loader.g.dart';
import 'package:cdl_pro/presentation/blocs/policy_cubit.dart';
import 'package:cdl_pro/presentation/pages/settings/policy_page.dart';
import 'package:cdl_pro/presentation/pages/settings/widgets/version_footer.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talker_flutter/talker_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    PackageInfo.setMockInitialValues(
      appName: 'Fixture',
      packageName: 'test',
      version: '2.3.4',
      buildNumber: '67',
      buildSignature: '',
    );
  });

  Future<void> show(
    WidgetTester tester,
    Widget child, {
    String lang = 'en',
  }) async {
    final locale = Locale(lang);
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
                theme: ThemeData(extensions: const [StudyTheme.dark]),
                locale: context.locale,
                localizationsDelegates: context.localizationDelegates,
                supportedLocales: context.supportedLocales,
                home: Scaffold(body: child),
              ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Five version taps open the shared Talker and copy a log entry', (
    tester,
  ) async {
    final logger = Talker(settings: TalkerSettings(useConsoleLogs: false));
    GetIt.I.registerSingleton<Talker>(logger);
    addTearDown(() => GetIt.I.unregister<Talker>());
    logger.info('Fixture message');
    String? clipboard;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = call.arguments['text'];
        }
        return null;
      },
    );
    await show(tester, const VersionFooter());
    final label = find.text('Version 2.3.4 (67)');
    for (var i = 0; i < 4; i++) {
      await tester.tap(label);
      await tester.pump();
    }
    expect(find.byType(TalkerScreen), findsNothing);
    await tester.tap(label);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TalkerScreen>(find.byType(TalkerScreen)).talker,
      same(logger),
    );
    await tester.tap(find.byTooltip('Copy log').first);
    await tester.pump();
    expect(clipboard, contains('Fixture message'));
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(label);
    await tester.pumpAndSettle();
    expect(find.byType(TalkerScreen), findsNothing);
  });
  for (final type in PolicyType.values) {
    final privacy = type == PolicyType.privacyPolicy;
    final name = privacy ? 'privacy_policy' : 'terms_of_use';
    final data =
        jsonDecode(File('assets/DB/$name/$name.json').readAsStringSync())
            as Map<String, dynamic>;
    test('Read $name in all supported languages without losing content', () {
      for (final lang in CodegenLoader.mapLocales.keys) {
        final doc = PolicyRepository.decode(data, type, lang)!;
        final source = privacy ? data[lang] : data['terms_of_use'][lang];
        expect(doc.title, source['title']);
        expect(doc.date, source['effective_date']);
        expect(doc.sections.map((s) => s.content), [
          for (final s in source['sections']) s['content'],
        ]);
      }
      expect(PolicyRepository.decode(data, type, 'xx'), isNull);
    });
    testWidgets('$name recovers from a read error with accessible text', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      final doc = PolicyRepository.decode(data, type, 'ru', cached: true)!;
      var count = 0;
      final cubit = PolicyCubit(() async {
        if (count++ == 0) throw StateError('fixture');
        return doc;
      });
      addTearDown(cubit.close);
      await show(
        tester,
        BlocProvider.value(
          value: cubit..open(),
          child: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: PolicyView(type: type, onBack: () {}),
          ),
        ),
        lang: 'ru',
      );
      final strings = CodegenLoader.mapLocales['ru']!;
      final retry = find.text(strings['catalogRetry']);
      await tester.ensureVisible(retry);
      await tester.pumpAndSettle();
      await tester.tap(retry);
      await tester.pumpAndSettle();
      expect(find.text(doc.title), findsOneWidget);
      expect(find.text(strings['policyCached']), findsOneWidget);
      expect(find.text(strings['policyOriginal']), findsOneWidget);
      expect(count, 2);
      expect(tester.takeException(), isNull);
    });
  }
}
