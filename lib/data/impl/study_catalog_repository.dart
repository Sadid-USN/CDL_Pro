import 'package:cdl_pro/domain/models/road_sign_model.dart';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:cdl_pro/core/extensions/app_language_ext.dart';
import 'package:cdl_pro/core/extensions/app_data_typex.dart';
import 'package:cdl_pro/core/extensions/chapters_extentions.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:cdl_pro/domain/models/pre_trip_inspection_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Only top-level study documents. User attempts have a separate repository.
class StudyCatalogRepository {
  const StudyCatalogRepository(this._store);
  final FirebaseFirestore _store;

  static List<RoadSignModel> decodeSigns(Iterable<Object?> documents) {
    final signs = <String, RoadSignModel>{};
    for (final doc in documents.whereType<Map<String, dynamic>>()) {
      signs.addAll(RoadSignResponse.fromJson(doc).signs);
    }
    return signs.values.toList()..sort((a, b) {
      final x = int.tryParse(a.id), y = int.tryParse(b.id);
      return x == null || y == null ? a.id.compareTo(b.id) : x.compareTo(y);
    });
  }

  static Stream<({List<RoadSignModel> signs, bool cached})> signsFrom(
    Stream<QuerySnapshot> source,
  ) async* {
    Future<List<RoadSignModel>> bundledSigns() async => decodeSigns([
      jsonDecode(
        await rootBundle.loadString('assets/DB/road_signs/road_signs.json'),
      ),
    ]);
    try {
      await for (final snapshot in source) {
        final cached = snapshot.metadata.isFromCache;
        final signs = decodeSigns(snapshot.docs.map((doc) => doc.data()));
        yield (
          signs: cached && signs.isEmpty ? await bundledSigns() : signs,
          cached: cached,
        );
      }
    } catch (error) {
      reportFailure('Load road signs', error);
      yield (signs: await bundledSigns(), cached: true);
    }
  }

  static Future<TestsDataModel> bundled(AppLanguage language) async {
    final name = 'tests_${language.code}';
    final path =
        language == AppLanguage.english
            ? 'assets/DB/tests/tests_data.json'
            : 'assets/DB/$name/$name.json';
    final bytes = await rootBundle.load(path);
    return compute(_decodeAsset, bytes, debugLabel: 'CDL offline catalog');
  }

  static TestsDataModel _decodeAsset(ByteData bytes) =>
      decodeTests([
        jsonDecode(
          utf8.decode(
            bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes),
          ),
        ),
      ])!;

  Stream<QuerySnapshot> watch(AppDataType type) => _store
      .collection(type.collectionName)
      .snapshots(
        includeMetadataChanges:
            type.isTests ||
            type == AppDataType.tripInseption ||
            type == AppDataType.roadSign,
      );

  static Future<List<PreTripChapter>> bundledInspection() async =>
      decodeInspection([await _inspectionAsset()]);

  static Future<Map<String, dynamic>> _inspectionAsset() async {
    final path = AppDataType.tripInseption.assetPath;
    final raw = await rootBundle.loadString('$path/pre_trip_inspection.json');
    return jsonDecode(raw) as Map<String, dynamic>;
  }

  static Stream<({List<PreTripChapter> chapters, bool cached})> inspectionFrom(
    Stream<QuerySnapshot> snapshots,
  ) async* {
    final local = await _inspectionAsset();
    var receivedServerData = false;
    await for (final snapshot in snapshots) {
      final cached = snapshot.metadata.isFromCache;
      final chapters = decodeInspection(
        snapshot.docs.map((doc) => doc.data()),
        local: local,
      );
      // Initial cached lessons can predate the bundled pressure checks.
      // Once online, retain server updates even if connectivity changes.
      if (!cached) receivedServerData = true;
      if (!receivedServerData && !matchesBundledChecks(chapters, local)) {
        continue;
      }
      yield (chapters: chapters, cached: cached);
    }
  }

  @visibleForTesting
  static bool matchesBundledChecks(
    List<PreTripChapter> chapters,
    Map<String, dynamic> local,
  ) {
    final air = chapters.where((c) => c.chapterId == 1).firstOrNull;
    if (air == null) return true;
    if (air.steps.any((step) => step.scene == null)) return false;
    final bundled = decodeInspection([
      local,
    ]).firstWhere((c) => c.chapterId == 1);
    return bundled.steps
        .where(
          (step) =>
              step.scene == AirBrakeScene.warning ||
              step.scene == AirBrakeScene.valves,
        )
        .every(air.steps.contains);
  }

  // Some source rows group several steps. Expand only for display, preserving source order.
  static Iterable<Map<String, dynamic>> _steps(List<dynamic> rows) sync* {
    for (final row in rows.cast<Map<String, dynamic>>()) {
      if (row['steps'] is List && !row.containsKey('en')) {
        yield* _steps(row['steps'] as List);
      } else {
        yield row;
      }
    }
  }

  // The legacy remote pre-trip document has an empty row where the asset
  // groups five steps. Recover just that row without discarding server edits.
  static List<PreTripChapter> decodeInspection(
    Iterable<Object?> documents, {
    Map<String, dynamic>? local,
  }) {
    final chapters = <PreTripChapter>[];
    final ids = <int>{};
    for (final doc in documents.whereType<Map<String, dynamic>>()) {
      if (!doc.containsKey('pre_trip_inspection')) continue;
      for (final row
          in (doc['pre_trip_inspection'] as List)
              .cast<Map<String, dynamic>>()) {
        final steps = List.of(row['steps'] as List);
        if (local != null &&
            row['chapter_id'] == 3 &&
            steps.length == 45 &&
            steps[6] is Map &&
            (steps[6] as Map).values.every((v) => v == '')) {
          final source = (local['pre_trip_inspection'] as List).firstWhere(
            (c) => c['chapter_id'] == 3,
          );
          steps[6] = source['steps'][6];
        }
        final chapter = PreTripChapter.fromJson({
          ...row,
          'steps': _steps(steps).toList(),
        });
        if (!ids.add(chapter.chapterId) ||
            chapter.chapterTitle.en.trim().isEmpty ||
            chapter.steps.isEmpty ||
            chapter.steps.any((s) => s.en.trim().isEmpty)) {
          throw const FormatException('Invalid inspection section');
        }
        chapters.add(chapter);
      }
    }
    return List.unmodifiable(chapters);
  }

  static Stream<({TestsDataModel? model, bool cached})> testsFrom(
    Stream<QuerySnapshot> stream,
  ) => decodeUpdates(
    stream.map(
      (snapshot) => (
        cached: snapshot.metadata.isFromCache,
        // Firestore reports the first snapshot as added documents.
        documents:
            snapshot.docChanges.isEmpty
                ? null
                : snapshot.docs
                    .map((doc) => doc.data())
                    .toList(growable: false),
      ),
    ),
  );

  /// Null means a metadata-only update. An empty list clears the catalog.
  static Stream<({TestsDataModel? model, bool cached})> decodeUpdates(
    Stream<({List<Object?>? documents, bool cached})> updates,
  ) {
    TestsDataModel? previous;
    return updates.asyncMap((update) async {
      final documents = update.documents;
      if (documents != null) {
        previous = null;
        previous = await compute(
          decodeTests,
          documents,
          debugLabel: 'CDL catalog',
        );
      }
      return (model: previous, cached: update.cached);
    });
  }

  static TestsDataModel? decodeTests(Iterable<Object?> documents) {
    final catalogs = documents.whereType<Map<String, dynamic>>().where(
      (data) => data.containsKey('chapters'),
    );
    if (catalogs.isEmpty) return null;
    if (catalogs.length != 1 ||
        catalogs.single['chapters'] is! Map<String, dynamic>) {
      throw const FormatException('Invalid test catalog');
    }
    final model = TestsDataModel.fromJson(catalogs.single);
    for (final chapter in model.chapters.toMap().values) {
      if (chapter.total <= 0 ||
          chapter.freeLimit < 0 ||
          chapter.freeLimit > chapter.total ||
          chapter.questions.isEmpty) {
        throw const FormatException('Invalid chapter');
      }
    }
    return model;
  }
}
