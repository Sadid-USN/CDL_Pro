import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:auto_route/auto_route.dart';
import 'package:cdl_pro/core/extensions/app_data_typex.dart';
import 'package:cdl_pro/core/utils/utils.dart';
import 'package:cdl_pro/presentation/blocs/settings_bloc/settings.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/views/views.dart';
import 'package:cdl_pro/router/routes.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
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
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () {
            context.router.pop();
          },
          icon: Icon(Icons.arrow_back_ios),
        ),
        centerTitle: true,
        title: Text(
          settings.selectedType.collectionName,
          style: Theme.of(context).textTheme.bodyLarge,
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: settings.collectionStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CdlProLoader());
          } else if (snapshot.hasError) {
            return Center(child: Text("Error: ${snapshot.error}"));
          } else if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No data found"));
          }

          final docs = snapshot.data!.docs;

          return settings.selectedType == AppDataType.roadSign
              ? RoadSignView(docs: docs)
              : PreTripInspectionView(docs: docs);
        },
      ),
    );
  }
}
