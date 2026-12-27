import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/core/utils/secure_storage_service.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  AuthService({
    required FirebaseAuth auth,
    required SecureStorageService storage,
    GoogleSignIn? google,
  }) : _auth = auth,
       _storage = storage,
       _google = google ?? GoogleSignIn.instance;

  final FirebaseAuth _auth;
  final SecureStorageService _storage;
  final GoogleSignIn _google;
  Future<void>? _initialization;
  bool _googleSession = false;

  Future<void> _initializeGoogle() async {
    try {
      await (_initialization ??= _google.initialize());
    } catch (_) {
      _initialization = null;
      rethrow;
    }
  }

  Future<UserCredential> signInWithGoogle() async {
    await _initializeGoogle();
    final account = await _google.authenticate();
    _googleSession = true;
    final token = account.authentication.idToken;
    if (token == null || token.isEmpty) {
      throw const GoogleSignInException(
        code: GoogleSignInExceptionCode.clientConfigurationError,
      );
    }
    return _auth.signInWithCredential(
      GoogleAuthProvider.credential(idToken: token),
    );
  }

  Future<UserCredential> signInWithApple() => _auth.signInWithProvider(
    AppleAuthProvider()
      ..addScope('email')
      ..addScope('name'),
  );

  Future<void> signOut({User? deletedUser}) async {
    final user = deletedUser ?? _auth.currentUser;
    final clearGoogle =
        _googleSession ||
        (user?.providerData.any((p) => p.providerId == 'google.com') ?? false);
    await _auth.signOut();
    if (clearGoogle) {
      try {
        await _initializeGoogle();
        await _google.signOut();
        _googleSession = false;
      } catch (error) {
        reportFailure('Clear Google session', error);
      }
    }
    try {
      await _storage.deleteToken();
    } catch (error) {
      reportFailure('Clear legacy session', error);
    }
  }
}
