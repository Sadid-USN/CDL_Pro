import 'dart:convert';

import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// One local snapshot per attempt. A guest never has a Firestore document.
class GuestProgressStore {
  GuestProgressStore(this.prefs);
  final SharedPreferences prefs;
  static const _prefix = 'guest.quiz.v1:';
  String _key(QuizKey key) =>
      '$_prefix${key.language}:${key.category}:${key.quizId}';

  QuizProgress? read(QuizKey key) {
    final raw = prefs.getString(_key(key));
    if (raw == null) return null;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    return QuizProgress(
      page: data['page'] as int,
      answers: Map<String, String>.from(data['answers']),
      elapsed: Duration(seconds: data['seconds'] as int),
      language: key.language,
    );
  }

  Future<void> save(QuizKey key, QuizProgress value) async {
    if (!await prefs.setString(
      _key(key),
      jsonEncode({
        'page': value.page,
        'answers': value.answers,
        'seconds': value.elapsed.inSeconds,
      }),
    )) {
      throw StateError('Local quiz write failed');
    }
  }

  Future<void> remove(QuizKey key) async {
    if (!await prefs.remove(_key(key))) {
      throw StateError('Local quiz reset failed');
    }
  }

  Iterable<QuizKey> get keys sync* {
    for (final name in prefs.getKeys().where((s) => s.startsWith(_prefix))) {
      final parts = name.substring(_prefix.length).split(':');
      if (parts.length == 3 &&
          const {'en', 'es', 'ru', 'uk'}.contains(parts.first) &&
          parts.last.startsWith('${parts[1]}_') &&
          !name.contains('/')) {
        yield (
          uid: null,
          language: parts.first,
          category: parts[1],
          quizId: parts.last,
        );
      }
    }
  }
}
