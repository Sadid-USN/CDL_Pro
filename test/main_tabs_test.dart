import 'dart:convert';
import 'dart:io';
import 'package:cdl_pro/core/config/app_wrapper/catalog_scope.dart';
import 'package:cdl_pro/presentation/blocs/purchase/purchase.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:cdl_pro/core/utils/user_holder.dart';
import 'package:cdl_pro/core/utils/study_card.dart';

import 'package:auto_route/auto_route.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/core/utils/version_service.dart';
import 'package:cdl_pro/data/impl/study_catalog_repository.dart';
import 'package:cdl_pro/generated/codegen_loader.g.dart';
import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';
import 'package:cdl_pro/presentation/blocs/settings_bloc/settings.dart';
import 'package:cdl_pro/presentation/blocs/test_catalog_cubit.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/widgets/app_bottom_navigation_bar.dart';
import 'package:cdl_pro/router/routes.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Purchases extends Cubit<PurchaseState> implements PurchaseBloc {
  _Purchases() : super(const PurchaseInitial());
  @override
  void add(PurchaseEvent event) => emit(const PremiumLoading());
  void finish() => emit(const PurchaseInitial());
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Progress extends Fake implements QuizProgressRepository {}

class _Version extends Fake implements VersionService {
  @override
  Future<bool> isUpdateRequired() async => false;
}

class _Profile extends Cubit<ProfileState> implements ProfileBloc {
  _Profile() : super(const ProfileState());
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Settings extends Cubit<SettingsState> implements SettingsBloc {
  _Settings() : super(SettingsState.initial());
  final requests = <AppLanguage>[];
  void switchLanguage(AppLanguage language) =>
      emit(state.copyWith(selectedLang: language));
  void selectSigns() =>
      emit(state.copyWith(selectedType: AppDataType.roadSign));
  @override
  Stream<CatalogSnapshot> watchTests(AppLanguage language) {
    requests.add(language);
    return Stream.value((
      model: StudyCatalogRepository.decodeTests([
        jsonDecode(File('assets/DB/tests/tests_data.json').readAsStringSync()),
      ]),
      cached: false,
    ));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });
  testWidgets(
    'Home, tests and settings share one route and preserve the catalog',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(375, 580);
      addTearDown(tester.view.reset);
      final router = AppRouter();
      final settings = _Settings();
      final profile = _Profile();
      final purchases = _Purchases();
      GetIt.I.registerSingleton<VersionService>(_Version());
      addTearDown(() => GetIt.I.unregister<VersionService>());
      addTearDown(settings.close);
      addTearDown(profile.close);
      addTearDown(router.dispose);
      final config = router.config(
        deepLinkBuilder: (_) => const DeepLink([MainRoute()]),
      );
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<PurchaseBloc>(create: (_) => purchases),
            BlocProvider<CDLTestsBloc>(
              create: (_) => CDLTestsBloc(_Progress(), UserHolder()),
            ),
            BlocProvider<SettingsBloc>.value(value: settings),
            BlocProvider<ProfileBloc>.value(value: profile),
          ],
          child: CatalogScope(
            child: EasyLocalization(
              supportedLocales: const [Locale('en')],
              startLocale: const Locale('en'),
              saveLocale: false,
              path: 'assets/translations',
              assetLoader: const CodegenLoader(),
              child: ScreenUtilInit(
                builder:
                    (context, _) => MaterialApp.router(
                      locale: context.locale,
                      localizationsDelegates: context.localizationDelegates,
                      supportedLocales: context.supportedLocales,
                      theme: ThemeData(extensions: const [StudyTheme.dark]),
                      routerConfig: config,
                    ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final bar = tester.element(find.byType(AppBottomNavigationBar));
      Future<void> tap(String text) async {
        await tester.tap(find.text(text).last);
        await tester.pumpAndSettle();
        expect(router.stack.map((p) => p.name), [MainRoute.name]);
        expect(tester.element(find.byType(AppBottomNavigationBar)), same(bar));
      }

      expect(settings.requests, [AppLanguage.english]);
      expect(bar.read<TestCatalogCubit>().state, isA<CatalogReady>());
      final indicator = find.byKey(const ValueKey('tab-indicator'));
      double x() => tester.getCenter(indicator).dx;
      final start = x();
      await tester.tap(find.text('Settings'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      final midway = x();
      expect(midway, greaterThan(start));
      expect(midway, lessThan(tester.getCenter(find.text('Settings').last).dx));
      await tester.tap(find.text('Tests'));
      await tester.pump();
      expect(x(), closeTo(midway, .01));
      await tester.pumpAndSettle();
      expect(x(), closeTo(tester.getCenter(find.text('Tests')).dx, .01));
      expect(find.text('General Knowledge'), findsOneWidget);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();
      final position = tester.getTopLeft(find.text('HazMat'));
      expect(position.dy, lessThan(580));
      await tap('Settings');
      expect(find.text('Language'), findsOneWidget);
      await tap('Tests');
      expect(tester.getTopLeft(find.text('HazMat')), position);
      await tester.ensureVisible(find.byKey(const ValueKey('hazMat')));
      await tester.pumpAndSettle();
      final beforeBlocks = tester.getTopLeft(find.text('HazMat'));
      await tester.tap(find.text('HazMat'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      final cards = find.byType(StudyCard);
      expect(tester.widget<StudyCard>(cards.first).onTap, isNotNull);
      expect(tester.widget<StudyCard>(cards.at(1)).onTap, isNull);
      purchases.finish();
      await tester.pumpAndSettle();
      expect(tester.widget<StudyCard>(cards.at(1)).onTap, isNotNull);
      expect(router.stack.map((page) => page.name), [MainRoute.name]);
      expect(tester.element(find.byType(AppBottomNavigationBar)), same(bar));
      expect(find.textContaining('1–30'), findsOneWidget);
      expect(find.textContaining('31–60'), findsOneWidget);
      expect(find.text('All questions'), findsOneWidget);
      await tap('Block 01');
      expect(find.text('Choose a question'), findsOneWidget);
      expect(find.text('Continue from question 1'), findsOneWidget);
      expect(find.text('31'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Block 02'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(find.text('HazMat')), beforeBlocks);
      expect(settings.requests, hasLength(1));
      await tap('Home');
      await tap('Start test');
      expect(settings.requests, [AppLanguage.english]);
      expect(ModalRoute.of(bar)?.popDisposition, RoutePopDisposition.doNotPop);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Start test'), findsOneWidget);
      await tap('CDL Tests');
      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(find.text('Start test'), findsOneWidget);
      expect(settings.requests, hasLength(1));
      settings.selectSigns();
      await tester.pumpAndSettle();
      await tap('Tests');
      expect(settings.requests, hasLength(1));
      expect(find.text('General Knowledge'), findsOneWidget);
      await tap('Settings');
      settings.switchLanguage(AppLanguage.spanish);
      await tester.pumpAndSettle();
      await tap('Tests');
      expect(settings.requests, [AppLanguage.english, AppLanguage.spanish]);

      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Home'));
      await tester.pump();
      expect(x(), closeTo(start, .01));
      await tester.pumpAndSettle();
    },
  );
}
