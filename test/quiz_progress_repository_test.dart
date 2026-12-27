import 'dart:convert';

import 'package:cdl_pro/data/impl/quiz_progress_repository_impl.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Database extends Fake implements FirebaseFirestore {
  final paths = <String>[];

  @override
  DocumentReference<Map<String, dynamic>> doc(String documentPath) {
    paths.add(documentPath);
    throw StateError('Offline test');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'writes and resets target the original nested path and prefs keys',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final store = _Database();
      final repo = QuizProgressRepositoryImpl(prefs, store);
      const key = (
        uid: 'fixture',
        category: 'hazMat',
        quizId: 'attempt',
        language: 'uk',
      );
      const path = 'CDLTestsUk/fixture/CDLTestsUk/attempt';
      final value = QuizProgress(
        page: 2,
        answers: {'prompt': 'A'},
        elapsed: const Duration(seconds: 17),
        language: 'uk',
      );
      await repo.save(key, value);
      expect(store.paths, [path]);
      expect(prefs.getInt('fixture_hazMat_attempt_currentPage'), 2);
      expect(
        jsonDecode(prefs.getString('fixture_hazMat_attempt_userAnswers')!),
        value.answers,
      );
      final restored = await repo.load(key);
      expect(restored?.elapsed, value.elapsed);
      expect(restored?.language, 'uk');
      await repo.clear(key, remote: false);
      expect(store.paths, [path, path]);
      expect(prefs.getKeys(), isEmpty);
      await repo.clear(key, remote: true);
      expect(store.paths, [path, path, path]);
    },
  );
}
