import 'core/config/app_wrapper/catalog_scope.dart';
import 'presentation/pages/home/launch_intro.dart';
import 'dart:async';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/core/core.dart';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/core/utils/utils.dart';
import 'package:cdl_pro/presentation/blocs/onboarding/onboarding.dart';
import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';
import 'package:cdl_pro/presentation/blocs/purchase/purchase.dart';
import 'package:cdl_pro/presentation/blocs/road_sign_bloc/road_sign_bloc.dart';
import 'package:cdl_pro/router/routes.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get_it/get_it.dart';
import 'package:rive/rive.dart' as rive;
import 'core/config/app_wrapper/localization_wrapper.dart';
import 'presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'presentation/blocs/settings_bloc/settings.dart';
import 'presentation/pages/home/onbording_page.dart';

void main() {
  initDiagnostics();
  runZonedGuarded(
    () async {
      WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
      FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

      await initDependencies();
      try {
        if (await rive.RiveNative.init() case rive.RiveNativeInitFailed(
          :final error,
        )) {
          reportFailure('Initialize Rive', error);
        }
      } catch (error) {
        reportFailure('Initialize Rive', error);
      }

      await SystemChrome.setPreferredOrientations([
        DeviceOrientation.portraitUp,
        DeviceOrientation.portraitDown,
        DeviceOrientation.landscapeLeft,
        DeviceOrientation.landscapeRight,
      ]);
      runApp(LaunchIntro(child: LocalizationWrapper(child: MyApp())));
      FlutterNativeSplash.remove();
    },
    (error, stack) {
      reportFailure('Unhandled Dart error', error);
    },
  );
}

class MyApp extends StatelessWidget {
  MyApp({super.key});

  final _autorouter = AppRouter();

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<SettingsBloc>(create: (_) => GetIt.I<SettingsBloc>()),
        BlocProvider<CDLTestsBloc>(create: (_) => GetIt.I<CDLTestsBloc>()),
        BlocProvider<RoadSignBloc>(create: (_) => GetIt.I<RoadSignBloc>()),
        BlocProvider<ProfileBloc>(create: (_) => GetIt.I<ProfileBloc>()),
        BlocProvider<PurchaseBloc>(create: (_) => GetIt.I<PurchaseBloc>()),
        BlocProvider<OnboardingCubit>(
          create: (_) => GetIt.I<OnboardingCubit>()..checkOnboarding(),
        ),
      ],
      child: CatalogScope(
        child: ScreenUtilInit(
          minTextAdapt: true,
          splitScreenMode: true,
          builder: (context, _) {
            final dark = context.select(
              (SettingsBloc bloc) => bloc.state.isDarkMode,
            );
            final mode = dark ? ThemeMode.dark : ThemeMode.light;
            final state = context.watch<OnboardingCubit>().state;
            if (state is! OnboardingCompleted) {
              return MaterialApp(
                debugShowCheckedModeBanner: false,
                theme: lightThemeData(),
                darkTheme: darkThemeData(),
                themeMode: mode,
                localizationsDelegates: context.localizationDelegates,
                supportedLocales: context.supportedLocales,
                locale: context.locale,
                home:
                    state is OnboardingRequired
                        ? const OnBoardingPage()
                        : const Scaffold(body: Center(child: CdlProLoader())),
              );
            }
            return BlocListener<ProfileBloc, ProfileState>(
              listenWhen: (prev, curr) => prev.user?.uid != curr.user?.uid,
              listener:
                  (context, state) =>
                      GetIt.I<UserHolder>().setUid(state.user?.uid),
              child: MaterialApp.router(
                theme: lightThemeData(),
                darkTheme: darkThemeData(),
                themeMode: mode,
                localizationsDelegates: context.localizationDelegates,
                supportedLocales: context.supportedLocales,
                locale: context.locale,
                debugShowCheckedModeBanner: false,
                title: 'CDL Pro',
                routerConfig: _autorouter.config(),
              ),
            );
          },
        ),
      ),
    );
  }
}
