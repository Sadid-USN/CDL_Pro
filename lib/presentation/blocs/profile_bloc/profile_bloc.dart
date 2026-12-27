import 'dart:async';
import 'package:cdl_pro/data/impl/auth_sevice.dart';
import 'package:cdl_pro/core/errors/error.dart';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/core/utils/secure_storage_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'profile_state.dart';
import 'provie_event.dart';

class ProfileBloc extends Bloc<AbstractProfileEvent, ProfileState> {
  StreamSubscription<User?>? _authSubscription;
  bool _closing = false;
  String? _password;
  final FirebaseAuth _auth;
  final AuthService _authService;
  final FirebaseFirestore firebaseStore;
  final SecureStorageService _storage;

  final SharedPreferences _prefs;

  // 🔑 ключи, чтобы не писать строку руками
  static const _kRememberMeKey = 'remember_me';
  static const _kEmailKey = 'saved_email';
  static const _kPasswordKey = 'saved_password';

  // ----------   КОНСТРУКТОР   ----------
  ProfileBloc({
    required SharedPreferences prefs,
    FirebaseAuth? auth,
    AuthService? authService,
    FirebaseFirestore? firestore,
    SecureStorageService? storage,
    bool initializeOnCreate = false,
  }) : _prefs = prefs,
       _auth = auth ?? FirebaseAuth.instance,
       _authService =
           authService ??
           AuthService(
             auth: auth ?? FirebaseAuth.instance,
             storage: storage ?? SecureStorageService(),
           ),
       firebaseStore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? SecureStorageService(),
       super(const ProfileState()) {
    on<SignInWithEmailAndPassword>(_signInWithEmailAndPassword);
    on<InitializeProfile>(_initializeProfile);
    on<UpdateProfile>(_updateProfile);
    on<SignUpWithEmailAndPassword>(_signUpWithEmailAndPassword);
    on<SignInWithGoogle>((_, emit) => _socialSignIn(emit, apple: false));
    on<SignInWithAppleEvent>((_, emit) => _socialSignIn(emit, apple: true));
    on<SignOut>(_signOut);
    on<DeleteAccount>(_deleteAccount);
    on<RememberMeChanged>(_onRememberMeChanged);
    on<RequestPasswordReset>(_requestPasswordReset);
    on<ResetAuthError>(_resetAuthError);

    if (initializeOnCreate) {
      add(InitializeProfile());
    }
  }

  Future<void> _resetAuthError(
    ResetAuthError event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(clearError: true));
  }

  Future<void> _requestPasswordReset(
    RequestPasswordReset event,
    Emitter<ProfileState> emit,
  ) async {
    if (state.isLoading || state.signedInUser != null) return;
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      await _auth.sendPasswordResetEmail(email: event.email.trim());
    } on FirebaseAuthException catch (error) {
      if (error.code != 'user-not-found') {
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: FirebaseErrorHandler.fromCode(error.code),
          ),
        );
        return;
      }
    } catch (error) {
      reportFailure('Request password reset', error);
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: FirebaseAuthErrorType.unknown,
        ),
      );
      return;
    }
    emit(state.copyWith(isLoading: false, resetSent: true));
  }

  // ───────── геттеры ─────────
  bool get isRemembered => _prefs.getBool(_kRememberMeKey) ?? false;
  String? getSavedEmail() => _prefs.getString(_kEmailKey);
  String? getSavedPassword() => isRemembered ? _password : null;

  Future<void> _savePassword(String? password) async {
    _password = password;
    try {
      await _storage.savePassword(password);
    } catch (error) {
      reportFailure('Update remembered password', error);
    } finally {
      // A failed secure write must never fall back to plaintext storage.
      await _prefs.remove(_kPasswordKey);
    }
  }

  Future<void> _onRememberMeChanged(
    RememberMeChanged event,
    Emitter<ProfileState> emit,
  ) async {
    await _prefs.setBool(_kRememberMeKey, event.rememberMe);

    if (event.rememberMe) {
      // сохраняем – либо из event, либо то, что уже есть в prefs
      final email =
          event.email?.isNotEmpty == true
              ? event.email!
              : _prefs.getString(_kEmailKey);
      final pass =
          event.password?.isNotEmpty == true ? event.password! : _password;

      if (email != null) await _prefs.setString(_kEmailKey, email);
      await _savePassword(pass);
    } else {
      await _prefs.remove(_kEmailKey);
      await _savePassword(null);
    }

    emit(
      state.copyWith(
        rememberMe: event.rememberMe,
        savedEmail: event.rememberMe ? _prefs.getString(_kEmailKey) : null,
      ),
    );
  }

  Future<void> _initializeProfile(
    InitializeProfile event,
    Emitter<ProfileState> emit,
  ) async {
    // Firebase restores the native session. ID tokens are not custom tokens.
    if (_closing) return;
    _authSubscription ??= _auth.authStateChanges().listen((user) {
      if (!_closing) add(UpdateProfile(user));
    });
    try {
      final legacy = _prefs.getString(_kPasswordKey);
      if (!isRemembered) {
        await _savePassword(null);
      } else if (legacy != null) {
        await _savePassword(legacy);
      } else {
        _password = await _storage.readPassword();
      }
      await _storage.deleteToken();
    } catch (error) {
      reportFailure('Restore login preferences', error);
    }
    final current = _auth.currentUser;
    emit(
      state.copyWith(
        user: current,
        clearUser: current == null,
        rememberMe: isRemembered,
        savedEmail: isRemembered ? getSavedEmail() : null,
      ),
    );
  }

  @override
  Future<void> close() async {
    _closing = true;
    await _authSubscription?.cancel();
    await super.close();
  }

  Future<void> _signInWithEmailAndPassword(
    SignInWithEmailAndPassword event,
    Emitter<ProfileState> emit,
  ) async {
    if (state.isLoading || state.signedInUser != null) return;
    emit(state.copyWith(isLoading: true, clearError: true));

    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: event.email,
        password: event.password,
      );

      if (state.rememberMe) {
        await _prefs.setString(_kEmailKey, event.email);
        await _savePassword(event.password);
      }

      emit(
        state.copyWith(user: cred.user, isLoading: false, errorMessage: null),
      );
    } on FirebaseAuthException catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: FirebaseErrorHandler.fromCode(e.code),
          shouldClearLoginFields: !state.rememberMe,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: FirebaseAuthErrorType.unknown,
        ),
      );
    }
  }

  Future<void> _signUpWithEmailAndPassword(
    SignUpWithEmailAndPassword event,
    Emitter<ProfileState> emit,
  ) async {
    if (state.isLoading || state.signedInUser != null) return;
    emit(state.copyWith(isLoading: true, clearError: true));

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: event.email,
        password: event.password,
      );

      final user = cred.user!;
      await user.updateDisplayName(event.name.trim());
      await firebaseStore.collection('users').doc(user.uid).set({
        'email': event.email,
        'displayName': event.name.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
      emit(
        state.copyWith(
          user: _auth.currentUser ?? user,
          isLoading: false,
          clearError: true,
        ),
      );
    } on FirebaseAuthException catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: FirebaseErrorHandler.fromCode(e.code),
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: FirebaseAuthErrorType.unknown,
        ),
      );
    }
  }

  Future<void> _socialSignIn(
    Emitter<ProfileState> emit, {
    required bool apple,
  }) async {
    if (state.isLoading || state.signedInUser != null) return;
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      final credential =
          apple
              ? await _authService.signInWithApple()
              : await _authService.signInWithGoogle();
      final user = credential.user!;
      if (credential.additionalUserInfo?.isNewUser == true) {
        unawaited(_saveProviderProfile(user, apple: apple));
      }
      emit(state.copyWith(user: user, isLoading: false, clearError: true));
    } on GoogleSignInException catch (error) {
      final cancelled = error.code == GoogleSignInExceptionCode.canceled;
      if (!cancelled) reportFailure('Google sign-in ${error.code.name}', error);
      final unavailable =
          error.code == GoogleSignInExceptionCode.clientConfigurationError ||
          error.code == GoogleSignInExceptionCode.providerConfigurationError;
      emit(
        state.copyWith(
          isLoading: false,
          clearError: cancelled,
          errorMessage:
              unavailable
                  ? FirebaseAuthErrorType.providerUnavailable
                  : FirebaseAuthErrorType.unknown,
        ),
      );
    } on FirebaseAuthException catch (error) {
      final cancelled = const {
        'canceled',
        'cancelled',
        'web-context-canceled',
        'user-canceled',
        'sign-in-canceled',
        'user-cancelled',
        'popup-closed-by-user',
      }.contains(error.code);
      final reason = FirebaseErrorHandler.fromProviderCode(error.code);
      if (!cancelled) {
        reportFailure(
          apple
              ? 'Apple sign-in ${reason.name}'
              : 'Google credential ${reason.name}',
          error,
        );
      }
      emit(
        state.copyWith(
          isLoading: false,
          clearError: cancelled,
          errorMessage: reason,
        ),
      );
    } catch (error) {
      reportFailure('Provider sign-in', error);
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: FirebaseAuthErrorType.unknown,
        ),
      );
    }
  }

  Future<void> _saveProviderProfile(User user, {required bool apple}) async {
    try {
      await firebaseStore.collection('users').doc(user.uid).set({
        'email': user.email,
        if (user.displayName != null) 'displayName': user.displayName,
        'createdAt': FieldValue.serverTimestamp(),
        if (apple) ...{
          'emailVerified': user.emailVerified,
          'isEmailHidden':
              user.email?.contains('privaterelay.appleid.com') ?? false,
          'authProvider': 'apple.com',
          'updatedAt': FieldValue.serverTimestamp(),
        },
      }, SetOptions(merge: true));
    } catch (error) {
      // Authentication succeeded even if profile metadata could not sync.
      reportFailure('Save provider profile', error);
    }
  }

  Future<void> _updateProfile(
    UpdateProfile event,
    Emitter<ProfileState> emit,
  ) async {
    // Ignore stale events from an older session. Active operations own loading.
    if (_authSubscription != null &&
        event.user?.uid != _auth.currentUser?.uid) {
      return;
    }
    emit(
      state.copyWith(
        user: event.user,
        clearUser: event.user == null,
        clearError: event.user != null,
      ),
    );
  }

  Future<void> _signOut(SignOut event, Emitter<ProfileState> emit) async {
    if (state.isLoading) return;
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      await _authService.signOut();
      emit(ProfileState(isNewUser: false, rememberMe: state.rememberMe));
    } catch (error) {
      reportFailure('Sign out', error);
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: FirebaseAuthErrorType.unknown,
        ),
      );
    }
  }

  Future<void> _deleteAccount(
    DeleteAccount event,
    Emitter<ProfileState> emit,
  ) async {
    final user = _auth.currentUser;
    if (state.isLoading ||
        user == null ||
        user.uid != state.signedInUser?.uid) {
      return;
    }
    emit(state.copyWith(isLoading: true, clearError: true));
    try {
      // 1. Удаляем данные пользователя
      await firebaseStore.collection('users').doc(user.uid).delete();

      // 2. Удаляем аккаунт в Firebase
      await user.delete();

      await _authService.signOut(deletedUser: user);

      await _prefs.remove(_kRememberMeKey);
      await _prefs.remove(_kEmailKey);
      await _savePassword(null);

      emit(
        const ProfileState(
          user: null,
          isLoading: false,
          errorMessage: null,
          isNewUser: false,
        ),
      );
    } catch (e) {
      reportFailure('Delete account', e);
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage:
              e is FirebaseAuthException
                  ? FirebaseErrorHandler.fromCode(e.code)
                  : FirebaseAuthErrorType.unknown,
        ),
      );
    }
  }
}
