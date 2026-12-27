import 'package:cdl_pro/data/impl/study_catalog_repository.dart';
import 'package:cdl_pro/presentation/blocs/settings_bloc/settings.dart';
import 'package:cdl_pro/presentation/blocs/test_catalog_cubit.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Keep one subscription across onboarding, navigation and tab changes.
class CatalogScope extends StatelessWidget {
  const CatalogScope({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final settings = context.read<SettingsBloc>();
    return BlocProvider(
      lazy: false,
      create:
          (_) => TestCatalogCubit(
            () => settings.watchTests(settings.state.selectedLang),
            fallback:
                () =>
                    StudyCatalogRepository.bundled(settings.state.selectedLang),
          ),
      child: BlocListener<SettingsBloc, SettingsState>(
        listenWhen: (a, b) => a.selectedLang != b.selectedLang,
        listener: (context, _) => context.read<TestCatalogCubit>().restart(),
        child: child,
      ),
    );
  }
}
