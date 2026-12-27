import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:cdl_pro/core/utils/date_formatters.dart';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/core/utils/secure_storage_service.dart';
import 'package:cdl_pro/core/utils/user_holder.dart';
import 'package:cdl_pro/data/impl/quiz_progress_repository_impl.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talker_flutter/talker_flutter.dart';

class _Store extends Fake implements FirebaseFirestore {}

class _User extends Fake implements User {
  @override
  String get uid => 'fixture';
}

class _Auth extends Fake implements FirebaseAuth {
  final changes = StreamController<User?>.broadcast();
  final resets = <String>[];
  @override
  Future<void> sendPasswordResetEmail({
    required String email,
    ActionCodeSettings? actionCodeSettings,
  }) async {
    resets.add(email);
    if (email.startsWith('missing')) {
      throw FirebaseAuthException(code: 'user-not-found');
    }
  }

  @override
  User? get currentUser => null;
  @override
  Stream<User?> authStateChanges() => changes.stream;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    FlutterSecureStorage.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  test('elapsed minutes do not wrap after an hour', () {
    expect(
      DateFormatters.formatDuration(const Duration(hours: 1, seconds: 3)),
      '60:03',
    );
  });

  for (final locale in ['en', 'ru', 'uk', 'es']) {
    test(
      'bundled $locale catalog parses with six chapters and HazMat quota',
      () {
        final suffix = locale == 'en' ? '' : '_$locale';
        final name = locale == 'en' ? 'tests_data' : 'tests$suffix';
        final file = File('assets/DB/tests$suffix/$name.json');
        final model = TestsDataModel.fromJson(
          jsonDecode(file.readAsStringSync()),
        );
        expect(model.chapters.toJson(), hasLength(6));
        expect(model.chapters.hazMat.freeLimit, 30);
        expect(model.chapters.hazMat.parsedQuestions.length, 60);
      },
    );
  }

  test('guest answers survive a fresh bloc and empty result is zero', () async {
    final bloc = CDLTestsBloc(
      QuizProgressRepositoryImpl(prefs, _Store()),
      UserHolder(),
    );
    expect(bloc.calculateResults()['percentage'], 0);
    final model = TestsDataModel.fromJson(
      jsonDecode(File('assets/DB/tests/tests_data.json').readAsStringSync()),
    );
    final question = model.chapters.hazMat.parsedQuestions.first;
    final loaded = bloc.stream.firstWhere((state) => state is QuizLoadedState);
    bloc.add(LoadQuizEvent([question], subcategory: 'hazMat'));
    await loaded;
    final answered = bloc.stream.first;
    bloc.add(AnswerQuestionEvent(question.question, question.correctOption));
    await answered;
    expect(bloc.calculateResults()['percentage'], 100);
    bloc.add(const SaveQuizProgressEvent());
    await bloc.close();
    final restored = CDLTestsBloc(
      QuizProgressRepositoryImpl(prefs, _Store()),
      UserHolder(),
    );
    addTearDown(restored.close);
    final ready = restored.stream.firstWhere((s) => s is QuizLoadedState);
    restored.add(LoadQuizEvent([question], subcategory: 'hazMat'));
    await ready;
    expect(restored.calculateResults()['percentage'], 100);
  });

  test('production diagnostics disable console and history', () {
    final settings = diagnosticSettings(debug: false);
    expect(settings.enabled, isFalse);
    expect(settings.useHistory, isFalse);
    expect(settings.useConsoleLogs, isFalse);
  });

  group('profile', () {
    late _Auth auth;
    late ProfileBloc bloc;
    setUp(() {
      auth = _Auth();
      bloc = ProfileBloc(prefs: prefs, auth: auth, firestore: _Store());
    });
    tearDown(() async {
      if (!bloc.isClosed) await bloc.close();
      await auth.changes.close();
    });
    test(
      'migrates a legacy remembered password and restores it on restart',
      () async {
        await prefs.setBool('remember_me', true);
        await prefs.setString('saved_password', 'fixture');
        for (var attempt = 0; attempt < 2; attempt++) {
          if (attempt > 0) {
            bloc = ProfileBloc(prefs: prefs, auth: auth, firestore: _Store());
          }
          final restored = bloc.stream.firstWhere((state) => state.rememberMe);
          bloc.add(InitializeProfile());
          await restored;
          expect(bloc.getSavedPassword(), 'fixture');
          expect(prefs.containsKey('saved_password'), isFalse);
          await bloc.close();
        }
      },
    );
    test(
      'reset uses Firebase and gives the same response for unknown addresses',
      () async {
        for (final email in [
          'driver@example.invalid',
          'missing@example.invalid',
        ]) {
          final sent = bloc.stream.firstWhere((s) => s.resetSent);
          bloc.add(RequestPasswordReset(email));
          expect((await sent).errorMessage, isNull);
          expect(auth.resets.last, email);
        }
      },
    );
    test('observer does not retain credentials or exception messages', () {
      final logger = Talker(settings: TalkerSettings(useConsoleLogs: false));
      final observer = AppBlocObserver(logger);
      observer.onEvent(
        bloc,
        const RememberMeChanged(rememberMe: true, password: 'private-fixture'),
      );
      observer.onError(bloc, StateError('private-fixture'), StackTrace.empty);
      expect(logger.history, hasLength(2));
      for (final entry in logger.history) {
        expect(entry.generateTextMessage(), isNot(contains('private-fixture')));
      }
    });
    test('expiration clears the active user', () async {
      final signedIn = bloc.stream.first;
      bloc.add(UpdateProfile(_User()));
      await signedIn;
      bloc.add(const UpdateProfile(null));
      await bloc.close();
      expect(bloc.state.user, isNull);
    });
    test('closing the profile cancels Firebase listener', () async {
      bloc.add(InitializeProfile());
      await Future<void>.delayed(Duration.zero);
      expect(auth.changes.hasListener, isTrue);
      await bloc.close();
      expect(auth.changes.hasListener, isFalse);
    });
    test('remember me keeps autofill without plaintext preferences', () async {
      final changed = bloc.stream.first;
      bloc.add(const RememberMeChanged(rememberMe: true, password: 'fixture'));
      await changed;
      expect(bloc.getSavedPassword(), 'fixture');
      expect(prefs.containsKey('saved_password'), isFalse);
      final cleared = bloc.stream.first;
      bloc.add(const RememberMeChanged(rememberMe: false));
      await cleared;
      expect(bloc.getSavedPassword(), isNull);
      expect(bloc.state.rememberMe, isFalse);
      expect(await SecureStorageService().readPassword(), isNull);
    });
  });
}
