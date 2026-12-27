import 'package:auto_route/auto_route.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cdl_pro/presentation/blocs/test_catalog_cubit.dart';
import 'views/category_blocks_view.dart';

/// Compatibility entry point for the original standalone route.
@RoutePage()
class OverviewCategoryPage extends StatelessWidget {
  const OverviewCategoryPage({
    super.key,
    required this.categoryKey,
    required this.model,
  });
  final String? categoryKey;
  final TestsDataModel? model;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: StudyTheme.of(context).background,
    body: BlocProvider(
      create: (_) => CatalogNavigation()..open(categoryKey ?? ''),
      child: Builder(
        builder: (context) {
          final nav = context.watch<CatalogNavigation>();
          final questions = nav.view == CatalogView.questions;
          return PopScope<void>(
            canPop: !questions,
            onPopInvokedWithResult: (didPop, _) {
              if (!didPop && questions) nav.back();
            },
            child: CategoryBlocksView(
              categoryKey: categoryKey,
              model: model,
              onBack: () => context.router.maybePop(),
            ),
          );
        },
      ),
    ),
  );
}
