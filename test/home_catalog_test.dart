import 'package:cdl_pro/core/config/app_wrapper/localization_wrapper.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/widgets.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/data/impl/study_catalog_repository.dart';
import 'package:cdl_pro/presentation/blocs/settings_bloc/settings.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Catalog implements StudyCatalogRepository {
  final streams = {
    for (final type in AppDataType.values)
      type: Stream<QuerySnapshot>.empty().asBroadcastStream(),
  };
  @override
  Stream<QuerySnapshot> watch(AppDataType type) => streams[type]!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'Unsupported locale falls back to English and explicit choice survives restart',
    (tester) async {
      final platform = tester.platformDispatcher;
      platform.localesTestValue = [const Locale('fr', 'CA')];
      addTearDown(platform.clearLocalesTestValue);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final bloc = SettingsBloc(_Catalog(), prefs: prefs);
      expect(bloc.currentLangCode, 'en');
      bloc.add(ChangeLanguage(AppLanguage.spanish));
      await tester.pumpAndSettle();
      expect(bloc.currentLangCode, 'es');
      addTearDown(bloc.close);
      platform.localesTestValue = [const Locale('ru', 'RU')];
      final next = SettingsBloc(_Catalog(), prefs: prefs);
      addTearDown(next.close);
      expect(next.currentLangCode, 'es');
      expect(next.state.selectedType, AppDataType.cdlTestsEs);
    },
  );
  testWidgets(
    'Dark by default, explicit light and dark choices survive restarts',
    (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final bloc = SettingsBloc(_Catalog(), prefs: prefs);
      addTearDown(bloc.close);
      expect(bloc.state.isDarkMode, isTrue);
      expect(prefs.containsKey('themeMode'), isFalse);
      for (var i = 0; i < 2; i++) {
        bloc.add(const ChangeTheme(isDarkMode: false));
        await tester.pumpAndSettle();
        expect(bloc.state.isDarkMode, isFalse);
      }
      final restored = SettingsBloc(_Catalog(), prefs: prefs);
      addTearDown(restored.close);
      expect(restored.state.isDarkMode, isFalse);
      restored.add(const ChangeTheme(isDarkMode: true));
      await tester.pumpAndSettle();
      expect(prefs.getBool('themeMode'), isTrue);
      final next = SettingsBloc(_Catalog(), prefs: prefs);
      addTearDown(next.close);
      expect(next.state.isDarkMode, isTrue);
    },
  );
  for (final entry
      in {
        'en': AppDataType.cdlTests,
        'ru': AppDataType.cdlTestsRu,
        'uk': AppDataType.cdlTestsUk,
        'es': AppDataType.cdlTestsEs,
      }.entries) {
    testWidgets('System locale chooses the initial catalog for ${entry.key}', (
      tester,
    ) async {
      tester.platformDispatcher.localesTestValue = [
        const Locale('de'),
        Locale(entry.key, 'US'),
      ];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final bloc = SettingsBloc(_Catalog(), prefs: prefs);
      addTearDown(bloc.close);
      expect(bloc.currentLangCode, entry.key);
      expect(bloc.state.selectedType, entry.value);
      expect(prefs.containsKey('selectedLang'), isFalse);
      await EasyLocalization.ensureInitialized();
      await tester.pumpWidget(
        LocalizationWrapper(
          initialLocale: Locale(bloc.currentLangCode),
          child: Builder(
            builder:
                (context) => Text(
                  context.locale.languageCode,
                  textDirection: TextDirection.ltr,
                ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(entry.key), findsOneWidget);
    });
    test(
      'Home opens matching catalog after road signs in ${entry.key}',
      () async {
        SharedPreferences.setMockInitialValues({'selectedLang': entry.key});
        final catalog = _Catalog();
        final bloc = SettingsBloc(
          catalog,
          prefs: await SharedPreferences.getInstance(),
        );
        expect(bloc.currentLangCode, entry.key);
        addTearDown(bloc.close);
        await bloc.stream.firstWhere((s) => s.collectionStream != null);
        for (final type in [
          AppDataType.tripInseption,
          AppDataType.roadSign,
          entry.value,
        ]) {
          final next = bloc.stream.first;
          bloc.add(
            ChangeType(type == entry.value ? AppDataType.cdlTests : type),
          );
          final state = await next;
          expect(state.selectedType, type);
          expect(state.collectionStream, same(catalog.streams[type]));
        }
      },
    );
  }
}
