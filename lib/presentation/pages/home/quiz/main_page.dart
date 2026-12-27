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
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => CatalogNavigation(),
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
        return PopScope<void>(
          canPop: active == MainTab.home,
          onPopInvokedWithResult: (didPop, result) {
            if (!didPop && active != MainTab.home) {
              if (active == MainTab.tests &&
                  context.read<CatalogNavigation>().back()) {
                return;
              }
              tabs.setActiveIndex(MainTab.home.index);
            }
          },
          child: Scaffold(
            backgroundColor: StudyTheme.of(context).background,
            appBar:
                active == MainTab.profile
                    ? AppBar(centerTitle: true, title: const Text('CDL Pro'))
                    : null,
            body: Stack(
              fit: StackFit.expand,
              children: [child, const VersionUpdateBanner()],
            ),
            bottomNavigationBar: AppBottomNavigationBar(
              activeTab: active,
              onTab: (tab) => tabs.setActiveIndex(tab.index),
            ),
          ),
        );
      },
    ),
  );
}
