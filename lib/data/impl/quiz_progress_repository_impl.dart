import 'dart:convert';

import 'package:cdl_pro/core/constants/quiz_collections.dart';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';

class QuizProgressRepositoryImpl implements QuizProgressRepository {
  QuizProgressRepositoryImpl(this._prefs, this._firestore);

  final SharedPreferences _prefs;
  final FirebaseFirestore _firestore;

  String _prefix(QuizKey key) => '${key.uid}_${key.category}_${key.quizId}';

  DocumentReference<Map<String, dynamic>> _document(QuizKey key) {
    final name = QuizCollections.forLanguage(key.language);
    return _firestore.doc('$name/${key.uid}/$name/${key.quizId}');
  }

  @override
  QuizProgress? cached(QuizKey key) {
    final prefix = _prefix(key);
    try {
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
  Future<QuizProgress?> load(QuizKey key) async {
    final local = cached(key);
    if (local != null) return local;
    try {
      final data = (await _document(key).get()).data();
      if (data == null) return null;
      return QuizProgress(
        page: data['currentPage'] ?? 0,
        answers: Map<String, String>.from(data['answers'] ?? {}),
        language: data['language'] ?? key.language,
        elapsed: Duration(seconds: data['elapsedTime'] ?? 0),
      );
    } catch (error) {
      reportFailure('Load quiz progress', error);
      return null;
    }
  }

  @override
  Future<void> save(QuizKey key, QuizProgress progress) async {
    final prefix = _prefix(key);
    try {
      final writes = await Future.wait([
        _prefs.setInt('${prefix}_currentPage', progress.page),
        _prefs.setString('${prefix}_userAnswers', jsonEncode(progress.answers)),
        _prefs.setString('${prefix}_language', progress.language),
        _prefs.setInt('${prefix}_elapsedTime', progress.elapsed.inSeconds),
      ]);
      if (writes.contains(false)) throw StateError('Cache write failed');
    } catch (error) {
      reportFailure('Cache quiz progress', error);
    }
    try {
      await _document(key).set({
        'quizId': key.quizId,
        'answers': progress.answers,
        'currentPage': progress.page,
        'language': progress.language,
        'elapsedTime': progress.elapsed.inSeconds,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (error) {
      reportFailure('Save quiz progress', error);
    }
  }

  @override
  Future<void> clear(QuizKey key, {required bool remote}) async {
    final prefix = _prefix(key);
    try {
      await Future.wait([
        for (final field in [
          'currentPage',
          'userAnswers',
          'language',
          'elapsedTime',
        ])
          _prefs.remove('${prefix}_$field'),
      ]);
    } catch (error) {
      reportFailure('Clear cached quiz progress', error);
    }
    if (!remote) return;
    try {
      await _document(key).delete();
    } catch (error) {
      reportFailure('Delete quiz progress', error);
    }
  }
}
