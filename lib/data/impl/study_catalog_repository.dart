import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:cdl_pro/core/extensions/app_language_ext.dart';
import 'package:cdl_pro/core/extensions/app_data_typex.dart';
import 'package:cdl_pro/core/extensions/chapters_extentions.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Only top-level study documents. User attempts have a separate repository.
class StudyCatalogRepository {
  const StudyCatalogRepository(this._store);
  final FirebaseFirestore _store;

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
      .snapshots(includeMetadataChanges: type.isTests);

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
