import 'dart:convert';
import 'guest_progress_store.dart';

import 'package:cdl_pro/core/constants/quiz_collections.dart';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QuizProgressRepositoryImpl implements QuizProgressRepository {
  QuizProgressRepositoryImpl(this._prefs, this._firestore, {this.currentUid})
    : _guest = GuestProgressStore(_prefs);
  final String? Function()? currentUid;
  final GuestProgressStore _guest;
  @override
  bool get hasGuestProgress => _guest.keys.isNotEmpty;

  final SharedPreferences _prefs;
  final FirebaseFirestore _firestore;

  // A read started before an answer or reset must never replace that change.
  final _revisions = <QuizKey, int>{};
  int _revision(QuizKey key) => _revisions[key] ?? 0;
  int _changed(QuizKey key) => _revisions[key] = _revision(key) + 1;

  String _prefix(QuizKey key) => '${key.uid}_${key.category}_${key.quizId}';

  DocumentReference<Map<String, dynamic>> _document(QuizKey key) {
    if (key.uid == null) throw StateError('Guest storage is local only');
    final name = QuizCollections.forLanguage(key.language);
    return _firestore.doc('$name/${key.uid}/$name/${key.quizId}');
  }

  String _openedKey(QuizKey key) =>
      key.uid == null
          ? 'guest.opened.v1:${key.language}:${key.category}:${key.quizId}'
          : '${_prefix(key)}_${key.language}_opened';

  @override
  Set<String> openedQuestions(QuizKey key) {
    try {
      return _prefs.getStringList(_openedKey(key))?.toSet() ?? {};
    } catch (error) {
      reportFailure('Read opened questions', error);
      return {};
    }
  }

  @override
  Future<void> saveOpenedQuestions(QuizKey key, Set<String> ids) async {
    try {
      if (!await _prefs.setStringList(_openedKey(key), ids.toList())) {
        throw StateError('Cache write failed');
      }
    } catch (error) {
      reportFailure('Cache opened questions', error);
    }
  }

  @override
  QuizProgress? cached(QuizKey key) {
    final prefix = _prefix(key);
    try {
      if (key.uid == null) return _guest.read(key);
      final page = _prefs.getInt('${prefix}_currentPage');
      if (page == null) return null;
      final raw = _prefs.getString('${prefix}_userAnswers');
      return QuizProgress(
        page: page,
        answers: raw == null ? {} : Map<String, String>.from(jsonDecode(raw)),
        language: _prefs.getString('${prefix}_language') ?? key.language,
        elapsed: Duration(seconds: _prefs.getInt('${prefix}_elapsedTime') ?? 0),
      );
    } catch (error) {
      reportFailure('Read cached quiz progress', error);
      return null;
    }
  }

  @override
  Future<QuizProgress?> readProgress(QuizKey key) async {
    final local = cached(key);
    if (key.uid == null) return local;
    try {
      final before = _revision(key);
      final snapshot = await _document(key).get();
      if (before != _revision(key)) return cached(key);
      if (snapshot.metadata.isFromCache && local?.language == key.language) {
        return local;
      }
      final data = snapshot.data();
      if (data != null) {
        final progress = _decode(data, key.language);
        if (progress.language != key.language) {
          throw StateError('Unexpected quiz language');
        }
        if (!snapshot.metadata.isFromCache &&
            !snapshot.metadata.hasPendingWrites) {
          await _cache(key, progress, synced: true);
        }
        return progress;
      }
      if (!snapshot.metadata.isFromCache && _synced(key)) {
        await clear(key, remote: false);
        return null;
      }
    } catch (error) {
      if (local?.language != key.language) rethrow;
      reportFailure('Refresh quiz progress', error);
    }
    return local?.language == key.language ? local : null;
  }

  @override
  Future<QuizProgress?> load(QuizKey key) async {
    final local = cached(key);
    // Keep legacy attempts that predate the language-specific collection keys.
    if (key.uid == null || local != null && local.language != key.language) {
      return local;
    }
    try {
      return await readProgress(key);
    } catch (error) {
      reportFailure('Load quiz progress', error);
      return local;
    }
  }

  bool _synced(QuizKey key) =>
      _prefs.getBool('${_prefix(key)}_synced') ?? false;

  QuizProgress _decode(Map<String, dynamic> data, String language) =>
      QuizProgress(
        page: data['currentPage'] ?? 0,
        answers: Map<String, String>.from(data['answers'] ?? {}),
        language: data['language'] ?? language,
        elapsed: Duration(seconds: data['elapsedTime'] ?? 0),
      );

  @override
  Future<Map<String, QuizProgress>> refreshAttempts({
    required String uid,
    required String category,
    required String language,
    required Set<String> quizIds,
  }) async {
    final result = <String, QuizProgress>{};
    if (quizIds.isEmpty) return result;
    final name = QuizCollections.forLanguage(language);
    final collection = _firestore.collection(name).doc(uid).collection(name);
    const batchSize = 30;
    for (var i = 0; i < quizIds.length; i += batchSize) {
      final ids = quizIds.skip(i).take(batchSize).toList();
      final versions = {
        for (final id in ids)
          id: _revision((
            uid: uid,
            category: category,
            language: language,
            quizId: id,
          )),
      };
      final snapshot =
          await collection.where(FieldPath.documentId, whereIn: ids).get();
      for (final doc in snapshot.docs) {
        if (doc.id.startsWith('${category}_')) {
          result[doc.id] = _decode(doc.data(), language);
        }
      }
      if (!snapshot.metadata.isFromCache &&
          !snapshot.metadata.hasPendingWrites) {
        for (final id in ids) {
          final key = (
            uid: uid,
            category: category,
            language: language,
            quizId: id,
          );
          if (versions[id] != _revision(key)) {
            result.remove(id);
            continue;
          }
          final value = result[id];
          if (value != null && value.language == language) {
            await _cache(key, value, synced: true);
          } else if (value == null && _synced(key)) {
            await clear(key, remote: false);
          }
        }
      }
      if (snapshot.metadata.isFromCache && snapshot.docs.length < ids.length) {
        throw StateError('Incomplete cached progress');
      }
    }
    return result;
  }

  Future<void> _cache(
    QuizKey key,
    QuizProgress progress, {
    bool synced = false,
  }) async {
    final prefix = _prefix(key);
    try {
      final writes = await Future.wait([
        _prefs.setBool('${prefix}_synced', synced),
        _prefs.setInt('${prefix}_currentPage', progress.page),
        _prefs.setString('${prefix}_userAnswers', jsonEncode(progress.answers)),
        _prefs.setString('${prefix}_language', progress.language),
        _prefs.setInt('${prefix}_elapsedTime', progress.elapsed.inSeconds),
      ]);
      if (writes.contains(false)) throw StateError('Cache write failed');
    } catch (error) {
      reportFailure('Cache quiz progress', error);
    }
  }

  Map<String, dynamic> _encode(QuizKey key, QuizProgress progress) => {
    'quizId': key.quizId,
    'answers': progress.answers,
    'currentPage': progress.page,
    'language': progress.language,
    'elapsedTime': progress.elapsed.inSeconds,
    'updatedAt': FieldValue.serverTimestamp(),
  };

  @override
  Future<void> save(QuizKey key, QuizProgress progress) async {
    try {
      if (key.uid == null) {
        await _guest.save(key, progress);
        return;
      }
      if (currentUid != null && currentUid!() != key.uid) return;
      final revision = _changed(key);
      final local = _cache(key, progress);
      // Queue writes in the same order as the confirmed answers.
      await Future.wait([
        local,
        _document(key).set(_encode(key, progress), SetOptions(merge: true)),
      ]);
      if (revision == _revision(key)) {
        await _prefs.setBool('${_prefix(key)}_synced', true);
      }
    } catch (error) {
      reportFailure('Save quiz progress', error);
    }
  }

  @override
  Future<int> transferGuestProgress(String uid) async {
    void checkSession() {
      if (uid.isEmpty || currentUid?.call() != uid) {
        throw StateError('Session changed');
      }
    }

    checkSession();
    var conflicts = 0;
    for (final source in _guest.keys.toList()) {
      checkSession();
      final value = _guest.read(source);
      if (value == null) continue;
      final target = (
        uid: uid,
        language: source.language,
        category: source.category,
        quizId: source.quizId,
      );
      if (cached(target) != null) {
        conflicts++;
        continue;
      }
      final ref = _document(target);
      final created = await _firestore.runTransaction<bool>((tx) async {
        checkSession();
        final snapshot = await tx.get(ref);
        checkSession();
        if (snapshot.exists || cached(target) != null) return false;
        tx.set(ref, _encode(target, value));
        return true;
      });
      checkSession();
      if (!created) {
        conflicts++;
        continue;
      }
      _changed(target);
      if (cached(target) == null) await _cache(target, value, synced: true);
      checkSession();
      await saveOpenedQuestions(target, {
        ...openedQuestions(target),
        ...openedQuestions(source),
      });
      checkSession();
      await clear(source, remote: false);
    }
    return conflicts;
  }

  @override
  Future<void> clear(QuizKey key, {required bool remote}) async {
    if (key.uid == null) {
      await Future.wait([_guest.remove(key), _prefs.remove(_openedKey(key))]);
      return;
    }
    _changed(key);
    final prefix = _prefix(key);
    try {
      await Future.wait([
        for (final field in [
          'synced',
          'currentPage',
          'userAnswers',
          'language',
          'elapsedTime',
        ])
          _prefs.remove('${prefix}_$field'),
        if (remote) _prefs.remove(_openedKey(key)),
      ]);
    } catch (error) {
      reportFailure('Clear cached quiz progress', error);
    }
    if (!remote || (currentUid != null && currentUid!() != key.uid)) return;
    try {
      await _document(key).delete();
    } catch (error) {
      reportFailure('Delete quiz progress', error);
    }
  }
}
