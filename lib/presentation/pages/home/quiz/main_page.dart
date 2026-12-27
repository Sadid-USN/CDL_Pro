import 'package:cdl_pro/presentation/blocs/update_cubit.dart';
import 'package:cdl_pro/core/utils/version_service.dart';
import 'package:get_it/get_it.dart';
import 'package:cdl_pro/presentation/blocs/account_navigation.dart';
import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';
import 'package:cdl_pro/presentation/blocs/auth_form_cubit.dart';
import 'package:cdl_pro/presentation/blocs/inspection_cubit.dart';
import 'package:cdl_pro/presentation/blocs/settings_bloc/settings.dart';
import 'package:auto_route/auto_route.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/version_update_banner.dart';
import 'package:cdl_pro/router/routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cdl_pro/presentation/blocs/test_catalog_cubit.dart';
import '../main_tab.dart';
import 'widgets/app_bottom_navigation_bar.dart';

@RoutePage()
class MainPage extends StatelessWidget {
  const MainPage({super.key});

  @override
  Widget build(BuildContext context) => MultiBlocProvider(
    providers: [
      BlocProvider(create: (_) => UpdateCubit(GetIt.I<VersionService>())),
      BlocProvider(create: (_) => CatalogNavigation()),
      BlocProvider(create: (_) => AccountNavigation()),
      BlocProvider(create: (_) => AuthFormCubit()),
      BlocProvider(
        create:
            (context) => InspectionCubit(
              () => context.read<SettingsBloc>().watchInspection(),
            ),
      ),
    ],
    child: AutoTabsRouter(
      routes: const [
        HomeRoute(),
        TestCatalogRoute(),
        SettingsRoute(),
        ProfileRoute(),
      ],
      duration:
          MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      transitionBuilder:
          (context, child, animation) =>
              MediaQuery.disableAnimationsOf(context)
                  ? child
                  : FadeTransition(opacity: animation, child: child),
      builder: (context, child) {
        final tabs = context.tabsRouter;
        final active = MainTab.values[tabs.activeIndex];
        final signedIn = context.select(
          (ProfileBloc b) => b.state.signedInUser != null,
        );
        final inspectionOpen = context.select(
          (InspectionCubit c) => c.state.view != InspectionView.home,
        );
        return PopScope<void>(
          canPop: active == MainTab.home && !inspectionOpen,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop && active == MainTab.home && inspectionOpen) {
              context.read<InspectionCubit>().back();
            } else if (!didPop &&
                active == MainTab.profile &&
                context.read<AccountNavigation>().back()) {
              return;
            } else if (!didPop &&
                active == MainTab.profile &&
                !signedIn &&
                context.read<AuthFormCubit>().back()) {
              return;
            } else if (!didPop && active == MainTab.profile) {
              tabs.setActiveIndex(tabs.previousIndex ?? MainTab.home.index);
            } else if (!didPop && active != MainTab.home) {
              if (active == MainTab.tests &&
                  context.read<CatalogNavigation>().back()) {
                return;
              }
              tabs.setActiveIndex(MainTab.home.index);
            }
          },
          child: Scaffold(
            backgroundColor: StudyTheme.of(context).background,
            body: Stack(
              fit: StackFit.expand,
              children: [
                child,
                VersionUpdateBanner(
                  active: active == MainTab.home && !inspectionOpen,
                ),
              ],
            ),
            bottomNavigationBar: AppBottomNavigationBar(
              activeTab:
                  active == MainTab.profile && signedIn
                      ? MainTab.settings
                      : active,
              onTab: (tab) {
                if (active == MainTab.profile) {
                  context.read<AccountNavigation>().back();
                  context.read<AuthFormCubit>().back();
                }
                if (active == MainTab.home && tab == active && inspectionOpen) {
                  context.read<InspectionCubit>().back();
                } else {
                  tabs.setActiveIndex(tab.index);
                }
              },
            ),
          ),
        );
      },
    ),
  );
}
