import 'dart:async';
import 'package:cdl_pro/data/impl/quiz_progress_repository_impl.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:cdl_pro/presentation/blocs/guest_transfer_cubit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef _Fields = Map<String, dynamic>;

class _Metadata extends Fake implements SnapshotMetadata {
  @override
  bool get isFromCache => false;
  @override
  bool get hasPendingWrites => false;
}

// Test doubles exercise the real Firestore transaction callback without a live project.
// ignore: subtype_of_sealed_class
class _Snapshot extends Fake implements DocumentSnapshot<_Fields> {
  _Snapshot(this.fields);
  final _Fields? fields;
  @override
  bool get exists => fields != null;
  @override
  _Fields? data() => fields;
  @override
  SnapshotMetadata get metadata => _Metadata();
}

// Only the test backend implements the plugin's sealed reference interface.
// ignore: subtype_of_sealed_class
class _Ref extends Fake implements DocumentReference<_Fields> {
  final _record = <String, _Fields>{};
  final delayed = <Completer<DocumentSnapshot<_Fields>>>[];
  _Fields? get fields => _record['data'];
  set fields(_Fields? value) {
    if (value == null) {
      _record.clear();
    } else {
      _record['data'] = value;
    }
  }

  @override
  Future<DocumentSnapshot<_Fields>> get([GetOptions? options]) async =>
      delayed.isEmpty ? _Snapshot(fields) : await delayed.removeAt(0).future;
  @override
  Future<void> set(_Fields data, [SetOptions? options]) async {
    fields = data;
  }
}

class _Transaction extends Fake implements Transaction {
  @override
  Future<DocumentSnapshot<T>> get<T extends Object?>(
    DocumentReference<T> ref,
  ) => ref.get();
  @override
  Transaction set<T>(DocumentReference<T> ref, T data, [SetOptions? options]) {
    (ref as _Ref).fields = data as _Fields;
    return this;
  }
}

class _Store extends Fake implements FirebaseFirestore {
  final refs = <String, _Ref>{};
  bool offline = false;
  @override
  _Ref doc(String path) => refs.putIfAbsent(path, _Ref.new);
  @override
  Future<T> runTransaction<T>(
    TransactionHandler<T> handler, {
    Duration timeout = const Duration(seconds: 30),
    int maxAttempts = 5,
  }) async {
    if (offline) throw StateError('offline');
    return handler(_Transaction());
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const guest = (
    uid: null,
    category: 'hazMat',
    language: 'ru',
    quizId: 'hazMat_1_2_30',
  );
  const account = (
    uid: 'owner',
    category: 'hazMat',
    language: 'ru',
    quizId: 'hazMat_1_2_30',
  );
  final value = QuizProgress(
    page: 3,
    answers: {'prompt': 'A'},
    elapsed: const Duration(seconds: 27),
    language: 'ru',
  );
  late _Store store;
  late SharedPreferences prefs;
  late QuizProgressRepositoryImpl repo;
  String? session;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    store = _Store();
    session = null;
    repo = QuizProgressRepositoryImpl(prefs, store, currentUid: () => session);
    await repo.save(guest, value);
    await repo.saveOpenedQuestions(guest, {'1', '4'});
  });
  test('guest reads, language isolation and reset are local only', () async {
    final fresh = QuizProgressRepositoryImpl(prefs, store);
    expect((await fresh.readProgress(guest))?.page, 3);
    expect((await fresh.load(guest))?.elapsed, value.elapsed);
    expect(fresh.openedQuestions(guest), {'1', '4'});
    expect(fresh.cached(account), isNull);
    expect(
      fresh.cached((
        uid: null,
        language: 'uk',
        category: guest.category,
        quizId: guest.quizId,
      )),
      isNull,
    );
    await fresh.clear(guest, remote: true);
    expect(fresh.hasGuestProgress, isFalse);
    expect(fresh.openedQuestions(guest), isEmpty);
    expect(store.refs, isEmpty);
  });
  test('declining or switching users cannot publish a guest attempt', () async {
    session = 'owner';
    final transfer = GuestTransferCubit(repo, 'owner');
    addTearDown(transfer.close);
    expect(transfer.state, GuestTransfer.offer);
    transfer.dismiss();
    await transfer.accept();
    session = 'other';
    await expectLater(repo.transferGuestProgress('owner'), throwsStateError);
    expect(store.refs, isEmpty);
    expect(repo.hasGuestProgress, isTrue);
  });
  test(
    'explicit transfer retries offline, then restores on a fresh installation',
    () async {
      session = 'owner';
      final transfer = GuestTransferCubit(repo, 'owner');
      addTearDown(transfer.close);
      store.offline = true;
      await transfer.accept();
      expect(transfer.state, GuestTransfer.failed);
      expect(repo.hasGuestProgress, isTrue);
      store.offline = false;
      await transfer.accept();
      expect(transfer.state, GuestTransfer.done);
      expect(repo.hasGuestProgress, isFalse);
      expect(repo.openedQuestions(account), {'1', '4'});
      expect(
        store.refs.keys.single,
        'CDLTestsRu/owner/CDLTestsRu/hazMat_1_2_30',
      );
      SharedPreferences.setMockInitialValues({});
      final other = QuizProgressRepositoryImpl(
        await SharedPreferences.getInstance(),
        store,
      );
      expect((await other.load(account))?.answers, value.answers);
      expect(other.cached(account)?.elapsed, value.elapsed);
      store.refs.values.single.fields!['currentPage'] = 8;
      expect((await other.readProgress(account))?.page, 8);
      store.refs.values.single.fields = null;
      expect(await other.readProgress(account), isNull);
    },
  );
  test('a stale refresh cannot erase a newer answer', () async {
    session = 'owner';
    final ref = store.doc('CDLTestsRu/owner/CDLTestsRu/hazMat_1_2_30');
    final response = Completer<DocumentSnapshot<_Fields>>();
    ref.delayed.add(response);
    final refresh = repo.readProgress(account);
    await repo.save(account, value);
    response.complete(_Snapshot(null));
    expect((await refresh)?.answers, value.answers);
    expect(repo.cached(account)?.answers, value.answers);
  });
  test('an existing Firebase attempt is never replaced', () async {
    session = 'owner';
    final ref = store.doc('CDLTestsRu/owner/CDLTestsRu/hazMat_1_2_30')
      ..fields = {'currentPage': 7};
    expect(await repo.transferGuestProgress('owner'), 1);
    expect(ref.fields, {'currentPage': 7});
    expect(repo.cached(guest)?.page, 3);
  });
}
