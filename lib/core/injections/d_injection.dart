import 'package:cdl_pro/data/impl/study_catalog_repository.dart';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/core/utils/secure_storage_service.dart';
import 'package:cdl_pro/core/utils/user_holder.dart';
import 'package:cdl_pro/core/utils/version_service.dart';
import 'package:cdl_pro/data/impl/impl.dart';
import 'package:cdl_pro/data/impl/quiz_progress_repository_impl.dart';
import 'package:cdl_pro/domain/domain.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:cdl_pro/presentation/blocs/onboarding/onboarding.dart';
import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';
import 'package:cdl_pro/presentation/blocs/purchase/purchase.dart';
import 'package:cdl_pro/presentation/blocs/road_sign_bloc/road_sign_bloc.dart';
import 'package:cdl_pro/presentation/blocs/settings_bloc/settings.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:talker_flutter/talker_flutter.dart';

final getIt = GetIt.instance;

void initDiagnostics() {
  final talker = TalkerFlutter.init(
    settings: diagnosticSettings(debug: kDebugMode),
  );
  getIt.registerSingleton<Talker>(talker);
  Bloc.observer = AppBlocObserver(talker);
  FlutterError.onError =
      (details) => reportFailure('Flutter framework', details.exception);
}

Future<void> initDependencies() async {
  final prefs = await SharedPreferences.getInstance();
  // Older versions stored a second language preference in EasyLocalization.
  final legacy = prefs.getString('locale');
  if (legacy != null) {
    if (!prefs.containsKey('selectedLang')) {
      await prefs.setString('selectedLang', legacy);
    }
    await prefs.remove('locale');
  }
  await EasyLocalization.ensureInitialized();
  await Firebase.initializeApp();
  getIt.registerLazySingleton<VersionService>(
    () => VersionService(
      Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
        ),
      ),
      prefs,
    ),
  );

  /* ───────────────  CORE SINGLETONS  ─────────────── */
  getIt.registerSingleton<SharedPreferences>(prefs);

  getIt.registerLazySingleton<FirebaseFirestore>(
    () => FirebaseFirestore.instance,
  );

  getIt.registerLazySingleton<AbstractUserRepo>(
    () => UserRepositoryImpl(FirebaseAuth.instance),
  );
  getIt.registerLazySingleton<SecureStorageService>(
    () => SecureStorageService(),
  );

  getIt.registerLazySingleton<AuthService>(
    () => AuthService(
      auth: FirebaseAuth.instance,
      storage: getIt<SecureStorageService>(),
    ),
  );

  /* ───────────────  UserHolder─────────────── */
  getIt.registerLazySingleton<UserHolder>(
    () =>
        UserHolder(current: () => getIt<ProfileBloc>().state.signedInUser?.uid),
  );

  /* ───────────────  APPLICATION BLoC’и / сервисы  ─────────────── */
  getIt.registerLazySingleton(
    () => StudyCatalogRepository(getIt<FirebaseFirestore>()),
  );
  getIt.registerLazySingleton<SettingsBloc>(
    () => SettingsBloc(getIt<StudyCatalogRepository>(), prefs: prefs),
  );

  getIt.registerLazySingleton<PurchaseBloc>(
    () =>
        PurchaseBloc()
          ..add(InitializePurchase())
          ..add(CheckPastPurchases()),
  );

  getIt.registerLazySingleton<RoadSignBloc>(
    () => RoadSignBloc(getIt<SharedPreferences>(), []),
  );

  getIt.registerLazySingleton<ProfileBloc>(
    () => ProfileBloc(
      initializeOnCreate: true,
      prefs: prefs,
      authService: getIt<AuthService>(),
    ),
  );
  getIt.registerLazySingleton<QuizProgressRepository>(
    () => QuizProgressRepositoryImpl(
      prefs,
      getIt<FirebaseFirestore>(),
      currentUid: () => getIt<UserHolder>().uid,
    ),
  );
  getIt.registerLazySingleton<CDLTestsBloc>(
    () => CDLTestsBloc(getIt<QuizProgressRepository>(), getIt<UserHolder>()),
  );
  getIt.registerLazySingleton<OnboardingCubit>(
    () => OnboardingCubit(prefs: prefs),
  );
}
