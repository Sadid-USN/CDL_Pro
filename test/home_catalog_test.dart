import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/data/impl/study_catalog_repository.dart';
import 'package:cdl_pro/presentation/blocs/settings_bloc/settings.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Catalog implements StudyCatalogRepository {
  final streams = {
    for (final type in AppDataType.values)
      type: Stream<QuerySnapshot>.empty().asBroadcastStream(),
  };
  @override
  Stream<QuerySnapshot> watch(AppDataType type) => streams[type]!;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  for (final entry
      in {
        'en': AppDataType.cdlTests,
        'ru': AppDataType.cdlTestsRu,
        'uk': AppDataType.cdlTestsUk,
        'es': AppDataType.cdlTestsEs,
      }.entries) {
    test(
      'Home opens matching catalog after road signs in ${entry.key}',
      () async {
        SharedPreferences.setMockInitialValues({'selectedLang': entry.key});
        final catalog = _Catalog();
        final bloc = SettingsBloc(
          catalog,
          prefs: await SharedPreferences.getInstance(),
        );
        expect(bloc.currentLangCode, entry.key);
        addTearDown(bloc.close);
        await bloc.stream.firstWhere((s) => s.collectionStream != null);
        for (final type in [
          AppDataType.tripInseption,
          AppDataType.roadSign,
          entry.value,
        ]) {
          final next = bloc.stream.first;
          bloc.add(
            ChangeType(type == entry.value ? AppDataType.cdlTests : type),
          );
          final state = await next;
          expect(state.selectedType, type);
          expect(state.collectionStream, same(catalog.streams[type]));
        }
      },
    );
  }
}
