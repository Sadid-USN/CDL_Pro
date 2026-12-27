import 'dart:async';
import 'dart:convert';
import 'package:cdl_pro/core/extensions/app_data_typex.dart';
import 'package:cdl_pro/data/impl/study_catalog_repository.dart';
import 'package:cdl_pro/core/extensions/app_language_ext.dart';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/domain/models/models.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../test_catalog_cubit.dart';
import 'settings_event.dart';
import 'settings_state.dart';

class SettingsBloc extends Bloc<AbstractSettingsEvent, SettingsState> {
  final StudyCatalogRepository _catalog;
  final SharedPreferences prefs;

  SettingsBloc(this._catalog, {required this.prefs})
    : super(
        SettingsState.initial().copyWith(
          isDarkMode: prefs.getBool('themeMode') ?? false,
          selectedLang: _getLanguageEnum(
            prefs.getString('selectedLang') ?? 'en',
          ),
        ),
      ) {
    on<LoadSavedLanguage>(_onLoadSavedLanguage);
    on<ChangeLanguage>(_onChangeLanguage);
    on<UploadData>(_onUploadData);
    on<IncrementTapCount>(_onIncrementTapCount);
    on<ChangeType>(_onChangeType);
    on<SetCollection>(_onSetCollection);
    on<ChangeTheme>(_onChangeTheme);
    on<LoadData>(_onLoadDataType);

    add(const LoadData());
  }

  Stream<QuerySnapshot>? get collection => state.collectionStream;
  String get currentLangCode => getLanguageCode(state.selectedLang);
  Future<void> saveCollectionToCache(
    String key,
    List<Map<String, dynamic>> data,
  ) async {
    final jsonString = jsonEncode(data);
    await prefs.setString(key, jsonString);
  }

  Future<List<Map<String, dynamic>>?> loadCollectionFromCache(
    String key,
  ) async {
    final jsonString = prefs.getString(key);
    if (jsonString == null) return null;

    final List<dynamic> decoded = jsonDecode(jsonString);
    return decoded.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<void> _onSetCollection(
    SetCollection event,
    Emitter<SettingsState> emit,
  ) async {
    final stream = _catalog.watch(event.collectionName);
    emit(state.copyWith(collectionStream: stream));
  }

  void _onLoadDataType(LoadData event, Emitter<SettingsState> emit) {
    final testsStream = _catalog.watch(state.selectedType);
    emit(state.copyWith(collectionStream: testsStream));
  }

  static AppDataType _testsType(AppLanguage language) => switch (language) {
    AppLanguage.english => AppDataType.cdlTests,
    AppLanguage.russian => AppDataType.cdlTestsRu,
    AppLanguage.ukrainian => AppDataType.cdlTestsUk,
    AppLanguage.spanish => AppDataType.cdlTestsEs,
  };

  // The persistent tests tab must never follow the signs or inspection stream.
  Stream<CatalogSnapshot> watchTests(AppLanguage language) =>
      StudyCatalogRepository.testsFrom(_catalog.watch(_testsType(language)));

  void _onChangeType(ChangeType event, Emitter<SettingsState> emit) {
    final type =
        event.newType == AppDataType.cdlTests
            ? _testsType(state.selectedLang)
            : event.newType;
    emit(
      state.copyWith(
        selectedType: type,
        collectionStream: _catalog.watch(type),
      ),
    );
  }

  void _onChangeTheme(ChangeTheme event, Emitter<SettingsState> emit) async {
    final newThemeMode = !state.isDarkMode;
    await prefs.setBool('themeMode', newThemeMode);
    emit(state.copyWith(isDarkMode: newThemeMode));
  }

  void _onIncrementTapCount(
    IncrementTapCount event,
    Emitter<SettingsState> emit,
  ) {
    emit(state.copyWith(tapCount: state.tapCount + 1));
  }

  Stream<QuerySnapshot> getQuizStream() => _catalog.watch(state.selectedType);

  void _onLoadSavedLanguage(
    LoadSavedLanguage event,
    Emitter<SettingsState> emit,
  ) {
    final savedLang = prefs.getString('selectedLang');
    if (savedLang != null) {
      final selectedType = _getLanguageEnum(savedLang);
      emit(state.copyWith(selectedLang: selectedType));
    }
  }

  void _onChangeLanguage(
    ChangeLanguage event,
    Emitter<SettingsState> emit,
  ) async {
    if (state.selectedLang == event.newLanguage) return;

    await prefs.setString('selectedLang', getLanguageCode(event.newLanguage));
    emit(state.copyWith(selectedLang: event.newLanguage));
    add(const LoadData());
  }

  Future<void> _onUploadData(
    UploadData event,
    Emitter<SettingsState> emit,
  ) async {
    emit(state.copyWith(loadingStatus: LoadingStatus.loading));

    try {
      final firebaseStore = FirebaseFirestore.instance;
      final quizCollection = firebaseStore.collection(
        state.selectedType.collectionName,
      );
      final assetPath = state.selectedType.assetPath;

      final manifestContent = await rootBundle.loadString('AssetManifest.json');
      final Map<String, dynamic> manifestMap = json.decode(manifestContent);

      final quizFiles =
          manifestMap.keys
              .where(
                (path) => path.startsWith(assetPath) && path.endsWith('.json'),
              )
              .toList();

      if (quizFiles.isEmpty) {
        throw Exception("Нет JSON-файлов в assets!!");
      }

      var batch = firebaseStore.batch();

      for (var path in quizFiles) {
        final jsonString = await rootBundle.loadString(path);
        final Map<String, dynamic> jsonData = json.decode(jsonString);
        final docRef = quizCollection.doc();

        switch (state.selectedType) {
          case AppDataType.cdlTests:
            final quizData = TestsDataModel.fromJson(jsonData);
            batch.set(docRef, quizData.toJson());
            break;
          case AppDataType.cdlTestsRu:
            final quizData = TestsDataModel.fromJson(jsonData);
            batch.set(docRef, quizData.toJson());
            break;
          case AppDataType.cdlTestsUk:
            final quizData = TestsDataModel.fromJson(jsonData);
            batch.set(docRef, quizData.toJson());
            break;
          case AppDataType.cdlTestsEs:
            final quizData = TestsDataModel.fromJson(jsonData);
            batch.set(docRef, quizData.toJson());
            break;
          case AppDataType.roadSign:
            final sign = RoadSignResponse.fromJson(jsonData);
            batch.set(docRef, sign.toJson());
            break;
          case AppDataType.tripInseption:
            final inspectionModel = PreTripInspectionListModel.fromJson(
              jsonData,
            );
            batch.set(docRef, inspectionModel.toJson());
            break;
          case AppDataType.termsOfUse:
            final terms = TermsOfUseModel.fromJson(jsonData);
            batch.set(docRef, terms.toJson());
            break;
          case AppDataType.privacyPolicy:
            final terms = PrivacyPolicyModel.fromJson(jsonData);
            batch.set(docRef, terms.toJson());
            break;
        }
      }

      await batch.commit();
      emit(state.copyWith(loadingStatus: LoadingStatus.completed));
    } catch (error) {
      reportFailure('Upload catalog', error);
      emit(state.copyWith(loadingStatus: LoadingStatus.error));
    }
  }

  /// Получение локализованного названия языка
  String getSelectedLangTitle(AppLanguage language) {
    switch (language) {
      case AppLanguage.english:
        return 'English';
      case AppLanguage.russian:
        return 'Русский';
      case AppLanguage.ukrainian:
        return 'Українська';
      case AppLanguage.spanish:
        return 'Español';
    }
  }

  static AppLanguage _getLanguageEnum(String code) =>
      AppLanguage.values.firstWhere(
        (language) => language.code == code,
        orElse: () => AppLanguage.english,
      );

  static String getLanguageCode(AppLanguage language) => language.code;
}
