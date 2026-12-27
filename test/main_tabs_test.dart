import 'package:cdl_pro/core/extensions/my_product_extension.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/presentation/pages/profile/widgets/social_sign_in.dart';
import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:firebase_auth/firebase_auth.dart' show User;
import 'package:cdl_pro/core/errors/error.dart';
import 'package:cdl_pro/presentation/pages/profile/widgets/user_avatar.dart';
import 'package:cdl_pro/presentation/pages/settings/settings_page.dart';
import 'package:cdl_pro/presentation/blocs/inspection_cubit.dart';
import 'package:flutter/services.dart';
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

class _Progress extends Fake implements QuizProgressRepository {
  final values = <QuizKey, QuizProgress>{};
  @override
  bool get hasGuestProgress => true;
  @override
  Future<QuizProgress?> load(QuizKey key) async => values[key];
  @override
  Future<QuizProgress?> readProgress(QuizKey key) {
    reads.add(key);
    return load(key);
  }

  final reads = <QuizKey>[];
  @override
  Set<String> openedQuestions(QuizKey key) => {};
  @override
  Future<void> saveOpenedQuestions(QuizKey key, Set<String> ids) async {}
  @override
  Future<void> save(QuizKey key, QuizProgress value) async {
    values[key] = value;
  }

  @override
  QuizProgress? cached(QuizKey key) => values[key];
  @override
  Future<Map<String, QuizProgress>> refreshAttempts({
    required String uid,
    required String category,
    required String language,
    required Set<String> quizIds,
  }) async => {};
}

class _Version extends Fake implements VersionService {
  @override
  Future<String?> availableUpdate() async => null;
}

class _Person extends Fake implements User {
  @override
  String get uid => 'fixture';
  @override
  bool get isAnonymous => false;
  @override
  String get displayName => 'Test Driver';
  @override
  String get email => 'test@example.invalid';
  @override
  String? get photoURL => null;
}

class _Profile extends Cubit<ProfileState> implements ProfileBloc {
  _Profile() : super(const ProfileState());
  final events = <AbstractProfileEvent>[];
  @override
  void add(AbstractProfileEvent event) {
    events.add(event);
    if (event is RequestPasswordReset) {
      emit(state.copyWith(isLoading: true, clearError: true));
    }
    if (event is ResetAuthError) emit(state.copyWith(clearError: true));
  }

  void finishReset({bool failed = false}) => emit(
    state.copyWith(
      isLoading: false,
      resetSent: !failed,
      errorMessage: failed ? FirebaseAuthErrorType.networkError : null,
    ),
  );

  void login() => emit(ProfileState(user: _Person()));
  void logout() => emit(const ProfileState());
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Settings extends Cubit<SettingsState> implements SettingsBloc {
  _Settings() : super(SettingsState.initial());
  @override
  String get currentLangCode => "en";
  @override
  void add(AbstractSettingsEvent event) {
    if (event is ChangeTheme) {
      emit(state.copyWith(isDarkMode: event.isDarkMode));
    }
    if (event is ChangeLanguage) switchLanguage(event.newLanguage);
  }

  final requests = <AppLanguage>[];
  void switchLanguage(AppLanguage language) =>
      emit(state.copyWith(selectedLang: language));
  @override
  Stream<InspectionSnapshot> watchInspection() => Stream.value((
    chapters: StudyCatalogRepository.decodeInspection([
      jsonDecode(
        File(
          'assets/DB/trip_inspection/pre_trip_inspection.json',
        ).readAsStringSync(),
      ),
    ]),
    cached: false,
  ));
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
    'Social sign-in offers Apple only on iOS and keeps Google accessible',
    (tester) async {
      final profile = _Profile();
      addTearDown(profile.close);
      for (final scale in [1.0, 2.0]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(extensions: const [StudyTheme.dark]),
            home: BlocProvider<ProfileBloc>.value(
              value: profile,
              child: MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                child: const Center(
                  child: SizedBox(width: 320, child: SocialSignIn()),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Google'));
        expect(profile.events.last, isA<SignInWithGoogle>());
        if (defaultTargetPlatform == TargetPlatform.iOS) {
          await tester.tap(find.text('Apple'));
          expect(profile.events.last, isA<SignInWithAppleEvent>());
        } else {
          expect(find.text('Apple'), findsNothing);
          expect(tester.getSize(find.byType(StudyAction)).width, 320);
        }
      }
    },
    variant: TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );
  testWidgets(
    'Settings can switch all languages with double text on a small screen',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      final settings = _Settings();
      addTearDown(settings.close);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<SettingsBloc>.value(value: settings),
            BlocProvider<PurchaseBloc>(create: (_) => _Purchases()),
            BlocProvider<ProfileBloc>(create: (_) => _Profile()),
          ],
          child: EasyLocalization(
            supportedLocales: const [
              Locale('en'),
              Locale('ru'),
              Locale('uk'),
              Locale('es'),
            ],
            startLocale: const Locale('en'),
            saveLocale: false,
            path: 'assets/translations',
            assetLoader: const CodegenLoader(),
            child: Builder(
              builder:
                  (context) => MaterialApp(
                    locale: context.locale,
                    localizationsDelegates: context.localizationDelegates,
                    supportedLocales: context.supportedLocales,
                    theme: ThemeData(extensions: const [StudyTheme.light]),
                    builder:
                        (context, child) => MediaQuery(
                          data: MediaQuery.of(context).copyWith(
                            textScaler: const TextScaler.linear(2),
                            disableAnimations: true,
                          ),
                          child: child!,
                        ),
                    home: const Scaffold(body: SettingsPage()),
                  ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tapLabel(String label) async {
        final target = find.text(label).last;
        await tester.ensureVisible(target);
        await tester.pumpAndSettle();
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      var locale = 'en';
      for (final (lang, code, choice) in [
        ('Русский', 'ru', AppLanguage.russian),
        ('Українська', 'uk', AppLanguage.ukrainian),
        ('Español', 'es', AppLanguage.spanish),
        ('English', 'en', AppLanguage.english),
      ]) {
        await tapLabel(CodegenLoader.mapLocales[locale]!['language']);
        await tapLabel(lang);
        expect(settings.state.selectedLang, choice);
        expect(
          find.text(CodegenLoader.mapLocales[code]!['settingsAccount']),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);
        locale = code;
      }
    },
  );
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
      GetIt.I.registerSingleton<QuizProgressRepository>(_Progress());
      addTearDown(() => GetIt.I.unregister<QuizProgressRepository>());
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
              create:
                  (_) => CDLTestsBloc(
                    GetIt.I<QuizProgressRepository>(),
                    UserHolder(),
                  ),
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
      expect(find.byType(UserAvatar), findsNothing);
      profile.login();
      await tester.pumpAndSettle();
      expect(find.text('TD'), findsOneWidget);
      profile.logout();
      await tester.pumpAndSettle();
      expect(find.byType(UserAvatar), findsNothing);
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
      profile.login();
      await tester.pumpAndSettle();
      expect(find.text('Test Driver'), findsOneWidget);
      expect(find.text('test@example.invalid'), findsOneWidget);
      expect(find.byType(UserAvatar), findsOneWidget);
      await tap('Test Driver');
      expect(find.text('Signed in'), findsOneWidget);
      expect(find.text('Transfer guest progress?'), findsOneWidget);
      await tester.ensureVisible(find.text('Not now'));
      await tester.pumpAndSettle();
      await tap('Not now');
      expect(find.text('Transfer guest progress?'), findsNothing);
      expect(find.bySemanticsLabel('Manage account'), findsNothing);
      expect(find.text('Contact Us'), findsNothing);
      expect(find.textContaining(_Person().uid), findsNothing);
      expect(find.byIcon(Icons.copy), findsNothing);
      expect(find.text('Privacy Policy'), findsNothing);
      expect(find.text('Terms of Use'), findsNothing);
      final remove = find.text('Delete account');
      await tester.ensureVisible(remove);
      await tester.pumpAndSettle();
      expect(
        tester.getTopLeft(remove).dy,
        greaterThan(tester.getBottomLeft(find.text('Sign out')).dy),
      );
      await tester.tap(remove);
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(profile.events.whereType<DeleteAccount>(), isEmpty);
      await tester.ensureVisible(find.text('Study progress'));
      await tester.pumpAndSettle();
      await tap('Study progress');
      expect(find.text('General Knowledge'), findsOneWidget);
      expect(find.text('0 of 800 answered'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tap('Attempt history');
      expect(find.text('Not started'), findsWidgets);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Language'), findsOneWidget);
      profile.logout();
      await tester.pumpAndSettle();
      expect(find.byType(UserAvatar), findsNothing);
      expect(find.text('Your account'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);
      expect(find.text('Terms of Use'), findsOneWidget);
      await tap('Your account');
      expect(find.text('Login'), findsWidgets);
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(2));
      Future<void> activate(String text) async {
        await tester.ensureVisible(find.text(text).last);
        await tester.pumpAndSettle();
        await tap(text);
      }

      await activate('Google');
      expect(profile.events.last, isA<SignInWithGoogle>());
      expect(find.text('Apple'), findsNothing);
      const address = 'driver@example.invalid';
      await tester.enterText(fields.first, address);
      await activate('Forgot password?');
      expect(find.byType(AlertDialog), findsOneWidget);
      final resetEmail = find.descendant(
        of: find.byType(AlertDialog),
        matching: fields,
      );
      expect(
        tester.widget<TextFormField>(resetEmail).controller!.text,
        address,
      );
      await tester.enterText(resetEmail, 'invalid');
      await tester.tap(find.text('Send reset link'));
      await tester.pumpAndSettle();
      expect(profile.events.whereType<RequestPasswordReset>(), isEmpty);
      const corrected = 'corrected@example.invalid';
      await tester.enterText(resetEmail, corrected);
      await tester.tap(find.text('Send reset link'));
      await tester.pump();
      expect(profile.events.last, const RequestPasswordReset(corrected));
      expect(find.text('Check your email'), findsNothing);
      profile.finishReset(failed: true);
      await tester.pumpAndSettle();
      expect(
        find.text('Check your internet connection and try again.'),
        findsOneWidget,
      );
      expect(
        tester.widget<TextFormField>(resetEmail).controller!.text,
        corrected,
      );
      await tester.ensureVisible(find.text('Send reset link'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send reset link'));
      await tester.pump();
      profile.finishReset();
      await tester.pumpAndSettle();
      expect(find.text('Check your email'), findsOneWidget);
      expect(find.textContaining('spam folder'), findsOneWidget);
      await tester.ensureVisible(find.text('Got it'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        tester.widget<TextFormField>(fields.first).controller!.text,
        corrected,
      );
      await tester.enterText(fields.first, address);
      await activate('New here? Sign up');
      expect(fields, findsNWidgets(4));
      expect(find.text('Apple'), findsNothing);
      await tester.enterText(fields.first, 'Driver');
      await tester.enterText(fields.at(2), 'fixture');
      await tester.enterText(fields.last, 'different');
      await activate('Create account');
      expect(find.text('Passwords don’t match'), findsOneWidget);
      expect(profile.events.whereType<SignUpWithEmailAndPassword>(), isEmpty);
      await tester.enterText(fields.last, 'fixture');
      await activate('Create account');
      expect(
        profile.events.last,
        const SignUpWithEmailAndPassword(address, 'fixture', name: 'Driver'),
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(fields, findsNWidgets(2));
      expect(
        tester.widget<TextFormField>(fields.last).controller!.text,
        isEmpty,
      );
      await tester.enterText(fields.last, 'fixture');
      await activate('Sign In');
      expect(
        profile.events.last,
        const SignInWithEmailAndPassword(address, 'fixture'),
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Your account'), findsOneWidget);
      await tester.tap(find.text('Appearance'));
      await tester.pumpAndSettle();
      expect(settings.state.isDarkMode, isTrue);
      await tap('Light');
      expect(settings.state.isDarkMode, isFalse);
      await tester.tap(find.text('Language'));
      await tester.pumpAndSettle();
      expect(find.text('Русский'), findsOneWidget);
      await tap('English');
      expect(settings.requests, [AppLanguage.english]);
      await tester.ensureVisible(find.text('Purchase Premium'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Purchase Premium'));
      // The medal keeps animating for as long as the sheet is open.
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Restore Purchases'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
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
      expect(find.text('0 / 60'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('All questions'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(find.text('All questions'), findsOneWidget);
      await tap('Start');
      expect(find.text('Choose a question'), findsOneWidget);
      expect(find.text('Continue from question 1'), findsOneWidget);
      expect(find.text('31'), findsNothing);
      await tester.tap(find.text('Continue from question 1'));
      await tester.pumpAndSettle();
      expect(find.text('Question 1 of 30'), findsOneWidget);
      final quiz = bar.read<CDLTestsBloc>();
      final question = (quiz.state as QuizLoadedState).question;
      final option = find.text(question.options[question.correctOption]!);
      await tester.ensureVisible(option);
      await tester.pumpAndSettle();
      await tester.tap(option);
      await tester.pumpAndSettle();
      expect((quiz.state as QuizLoadedState).score.answered, 0);
      final confirm = find.text('Confirm answer');
      await tester.ensureVisible(confirm);
      await tester.pumpAndSettle();
      await tester.tap(confirm);
      await tester.pumpAndSettle();
      expect((quiz.state as QuizLoadedState).score.correct, 1);
      final next = find.text('Next question');
      await tester.ensureVisible(next);
      await tester.pumpAndSettle();
      await tester.tap(next);
      await tester.pumpAndSettle();
      expect(find.text('Question 2 of 30'), findsOneWidget);
      expect((quiz.state as QuizLoadedState).pendingOption, isNull);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exit').last);
      await tester.pumpAndSettle();
      expect(find.text('Choose a question'), findsOneWidget);
      final cues = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('cdl_pro/quiz_audio'),
        (call) async {
          cues.add(call.arguments as String);
          return null;
        },
      );
      final progress = GetIt.I<QuizProgressRepository>() as _Progress;
      expect(progress.values.keys.single, progress.reads.last);
      expect(progress.values.values.single.answers.length, 1);
      expect(find.textContaining('Continue from question'), findsOneWidget);
      await tester.tap(find.text('Continue from question 2'));
      await tester.pumpAndSettle();
      expect((quiz.state as QuizLoadedState).score.answered, 1);
      final questions = (quiz.state as QuizLoadedState).allQuestions;
      for (final q in questions.skip(1)) {
        final option = q.options.keys.firstWhere(
          (key) => key != q.correctOption,
        );
        quiz.add(AnswerQuestionEvent(q.question, option));
        await tester.pump();
        if (q != questions.last) {
          quiz.add(const NextQuestionsEvent());
          await tester.pump();
        }
      }
      await tester.pumpAndSettle();
      Future<void> press(String text) async {
        final button = find.text(text);
        await tester.scrollUntilVisible(
          button,
          200,
          scrollable: find.byType(Scrollable).last,
        );
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      final finish = find.text(
        CodegenLoader.mapLocales['en']!['completeTheTest'],
      );
      await tester.ensureVisible(finish);
      await tester.pumpAndSettle();
      await tester.tap(finish);
      await tester.pumpAndSettle();
      expect(find.text('TEST NOT PASSED'), findsOneWidget);
      await press('Review mistakes');
      expect(find.text(questions[1].question), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('TEST NOT PASSED'), findsOneWidget);
      expect(cues, ['failed']);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Choose a question'), findsOneWidget);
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
      final inspection = find.text('Pre Trip Inspection');
      await tester.scrollUntilVisible(
        inspection,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      await tap('Pre Trip Inspection');
      await tester.scrollUntilVisible(
        find.text('Steps: 49'),
        150,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pumpAndSettle();
      expect(find.text('Steps: 49'), findsOneWidget);
      await tester.ensureVisible(find.byKey(const ValueKey('inspection-1')));
      await tap('Air brake test');
      expect(find.text('Step 1 / 8'), findsOneWidget);
      expect(find.text('Listen'), findsOneWidget);
      await tap('Next');
      expect(find.text('Step 2 / 8'), findsOneWidget);
      await tap('Tests');
      await tap('Home');
      expect(find.text('Step 2 / 8'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Steps: 8'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Start test'), findsOneWidget);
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
