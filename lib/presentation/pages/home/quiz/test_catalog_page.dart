import 'package:auto_route/auto_route.dart';
import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';
import 'package:cdl_pro/presentation/blocs/test_catalog_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../main_tab.dart';
import 'views/cdl_tests_view.dart';
import 'views/category_blocks_view.dart';

@RoutePage()
class TestCatalogPage extends StatelessWidget {
  const TestCatalogPage({super.key});

  @override
  Widget build(BuildContext context) {
    final tabs = context.tabsRouter;
    return CatalogContent(
      onBack: () => tabs.setActiveIndex(MainTab.home.index),
      onProfile: () => tabs.setActiveIndex(MainTab.profile.index),
    );
  }
}

class CatalogContent extends StatelessWidget {
  const CatalogContent({
    super.key,
    required this.onBack,
    required this.onProfile,
  });
  final VoidCallback onBack, onProfile;

  @override
  Widget build(BuildContext context) {
    final nav = context.watch<CatalogNavigation>();
    final guest = context.select((ProfileBloc bloc) {
      final user = bloc.state.user;
      return user == null || user.isAnonymous;
    });
    return BlocBuilder<TestCatalogCubit, CatalogState>(
      builder: (context, state) {
        final model = state is CatalogReady ? state.data.model : null;
        final view = model == null ? CatalogView.categories : nav.view;
        return AnimatedSwitcher(
          duration:
              MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeIn,
          child: switch (view) {
            CatalogView.blocks || CatalogView.questions => CategoryBlocksView(
              key: ValueKey(nav.state?.category),
              categoryKey: nav.state?.category,
              model: model,
              onBack: nav.back,
            ),
            CatalogView.categories => CDLTestsView(
              state: state,
              guest: guest,
              onBack: () {
                if (!nav.back()) onBack();
              },
              onProfile: onProfile,
              onRetry: context.read<TestCatalogCubit>().retry,
              onCategory: (key, _) => nav.open(key),
            ),
          },
        );
      },
    );
  }
}
