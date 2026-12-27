import 'dart:async';
import 'package:cdl_pro/core/errors/error.dart';
import 'package:cdl_pro/core/utils/secure_storage_service.dart';
import 'package:cdl_pro/data/impl/auth_sevice.dart';
import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Account extends Fake implements GoogleSignInAccount {
  @override
  GoogleSignInAuthentication get authentication =>
      const GoogleSignInAuthentication(idToken: 'fixture');
}

class _Google extends Fake implements GoogleSignIn {
  bool failInit = false;
  bool failLogout = false;
  int initialized = 0;
  int starts = 0;
  int exits = 0;
  GoogleSignInExceptionCode? failure;
  @override
  Future<void> initialize({
    String? clientId,
    String? serverClientId,
    String? nonce,
    String? hostedDomain,
  }) async {
    initialized++;
    if (failInit) throw StateError("init");
  }

  @override
  Future<GoogleSignInAccount> authenticate({
    List<String> scopeHint = const [],
  }) async {
    starts++;
    if (failure != null) throw GoogleSignInException(code: failure!);
    return _Account();
  }

  @override
  Future<void> signOut() async {
    exits++;
    if (failLogout) throw StateError("logout");
  }
}

class _User extends Fake implements User {
  _User(this.uid);
  @override
  final String uid;
  @override
  bool get isAnonymous => false;
  @override
  List<UserInfo> get providerData => [];
}

class _Credential extends Fake implements UserCredential {
  _Credential(this.user);
  @override
  final User user;
  @override
  AdditionalUserInfo? get additionalUserInfo => null;
}

class _Auth extends Fake implements FirebaseAuth {
  @override
  User? currentUser;
  final changes = StreamController<User?>.broadcast();
  @override
  Stream<User?> authStateChanges() => changes.stream;
  Completer<void>? logout;
  String? failure;
  int logins = 0;
  Future<UserCredential> login(String provider) async {
    if (failure != null) throw FirebaseAuthException(code: failure!);
    final user = _User('$provider-${++logins}');
    currentUser = user;
    changes.add(user);
    return _Credential(user);
  }

  @override
  Future<UserCredential> signInWithProvider(AuthProvider provider) {
    expect(provider, isA<AppleAuthProvider>());
    expect(
      (provider as AppleAuthProvider).scopes,
      unorderedEquals(['email', 'name']),
    );
    return login(provider.providerId);
  }

  @override
  Future<UserCredential> signInWithCredential(AuthCredential credential) {
    expect(credential.providerId, 'google.com');
    return login(credential.providerId);
  }

  @override
  Future<void> signOut() async {
    currentUser = null;
    changes.add(null);
    await logout?.future;
  }
}

class _Store extends Fake implements FirebaseFirestore {}

class _Storage extends Fake implements SecureStorageService {
  @override
  Future<void> deleteToken() async {}
  @override
  Future<void> savePassword(String? password) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late ProfileBloc bloc;
  late _Auth auth;
  late _Google google;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    auth = _Auth();
    google = _Google();
    final storage = _Storage();
    final store = _Store();
    bloc = ProfileBloc(
      prefs: await SharedPreferences.getInstance(),
      auth: auth,
      firestore: store,
      storage: storage,
      authService: AuthService(auth: auth, google: google, storage: storage),
    );
    bloc.add(InitializeProfile());
    await Future<void>.delayed(Duration.zero);
  });
  tearDown(() async {
    await bloc.close();
    await auth.changes.close();
  });
  Future<ProfileState> run(AbstractProfileEvent event) {
    final result = bloc.stream.firstWhere((s) => !s.isLoading);
    bloc.add(event);
    return result.timeout(const Duration(seconds: 3));
  }

  test('Google logout finishes before another sign-in can start', () async {
    expect((await run(SignInWithGoogle())).signedInUser?.uid, 'google.com-1');
    auth.logout = Completer();
    final done = run(SignOut());
    await Future<void>.delayed(Duration.zero);
    bloc.add(SignInWithGoogle());
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.isLoading, isTrue);
    expect(google.starts, 1);
    auth.logout!.complete();
    expect((await done).signedInUser, isNull);
    expect(google.exits, 1);
    expect((await run(SignInWithGoogle())).signedInUser?.uid, 'google.com-2');
    expect(google.initialized, 1);
  });
  test('initialization failures can be retried without restarting', () async {
    google.failInit = true;
    expect(
      (await run(SignInWithGoogle())).errorMessage,
      FirebaseAuthErrorType.unknown,
    );
    google.failInit = false;
    expect((await run(SignInWithGoogle())).signedInUser, isNotNull);
    expect(google.initialized, 2);
  });
  test('Google cleanup failure does not block another provider', () async {
    await run(SignInWithGoogle());
    google.failLogout = true;
    expect((await run(SignOut())).signedInUser, isNull);
    expect(
      (await run(SignInWithAppleEvent())).signedInUser?.uid,
      'apple.com-2',
    );
  });
  test('stale logout notification cannot clear a new account', () async {
    final login = await run(SignInWithGoogle());
    auth.changes.add(null);
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.signedInUser, same(login.signedInUser));
  });
  test('Apple can sign in again and switch to Google', () async {
    for (var i = 1; i <= 2; i++) {
      expect(
        (await run(SignInWithAppleEvent())).signedInUser?.uid,
        'apple.com-$i',
      );
      await run(SignOut());
    }
    expect(google.initialized, 0);
    expect((await run(SignInWithGoogle())).signedInUser?.uid, 'google.com-3');
  });
  test('cancelled providers clear loading and allow retry', () async {
    google.failure = GoogleSignInExceptionCode.canceled;
    expect((await run(SignInWithGoogle())).errorMessage, isNull);
    for (final code in ['canceled', 'web-context-canceled']) {
      auth.failure = code;
      final cancelled = await run(SignInWithAppleEvent());
      expect(cancelled.errorMessage, isNull);
      expect(cancelled.signedInUser, isNull);
    }
    auth.failure = null;
    expect((await run(SignInWithAppleEvent())).signedInUser, isNotNull);
  });
  test('configuration and provider conflicts have specific errors', () async {
    google.failure = GoogleSignInExceptionCode.clientConfigurationError;
    expect(
      (await run(SignInWithGoogle())).errorMessage,
      FirebaseAuthErrorType.providerUnavailable,
    );
    auth.failure = 'account-exists-with-different-credential';
    expect(
      (await run(SignInWithAppleEvent())).errorMessage,
      FirebaseAuthErrorType.providerConflict,
    );
    auth.failure = 'network-request-failed';
    expect(
      (await run(SignInWithAppleEvent())).errorMessage,
      FirebaseAuthErrorType.networkError,
    );
  });
}
