import 'package:cdl_pro/presentation/blocs/inspection_cubit.dart';
import 'package:auto_route/auto_route.dart';
import 'package:cdl_pro/core/extensions/app_data_typex.dart';
import 'package:cdl_pro/core/utils/utils.dart';
import 'package:cdl_pro/presentation/blocs/settings_bloc/settings.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/views/views.dart';
import 'package:cdl_pro/router/routes.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cdl_pro/presentation/blocs/test_catalog_cubit.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'test_catalog_page.dart';

@RoutePage()
class MainCategoryPage extends StatelessWidget {
  const MainCategoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsBloc>().state;
    if (settings.selectedType.isTests) {
      // Keep the previous standalone catalog URL usable.
      return BlocProvider(
        create: (_) => CatalogNavigation(),
        child: BlocBuilder<CatalogNavigation, CatalogSelection?>(
          builder:
              (context, category) => PopScope<void>(
                canPop: category == null,
                onPopInvokedWithResult: (didPop, _) {
                  if (!didPop) context.read<CatalogNavigation>().back();
                },
                child: Scaffold(
                  backgroundColor: StudyTheme.of(context).background,
                  body: CatalogContent(
                    onBack: () => context.router.maybePop(),
                    onProfile:
                        () => context.router.navigate(
                          const MainRoute(children: [ProfileRoute()]),
                        ),
                  ),
                ),
              ),
        ),
      );
    }
    if (settings.selectedType == AppDataType.tripInseption) {
      return BlocProvider(
        create:
            (context) =>
                InspectionCubit(context.read<SettingsBloc>().watchInspection)
                  ..open(),
        child: BlocBuilder<InspectionCubit, InspectionState>(
          builder: (context, state) {
            void back() {
              if (state.selected == null) {
                context.router.maybePop();
              } else {
                context.read<InspectionCubit>().back();
              }
            }

            return PopScope<void>(
              canPop: state.selected == null,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) back();
              },
              child: Scaffold(
                backgroundColor: StudyTheme.of(context).background,
                body: SafeArea(
                  top: false,
                  child: PreTripInspectionView(state: state, onBack: back),
                ),
              ),
            );
          },
        ),
      );
    }
    return Scaffold(
      backgroundColor: StudyTheme.of(context).background,
      body: SafeArea(
        child: RoadSignView(
          source: settings.collectionStream,
          onBack: () => context.router.maybePop(),
        ),
      ),
    );
  }
}
