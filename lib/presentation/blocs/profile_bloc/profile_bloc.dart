import 'dart:async';
import 'dart:io';
import 'package:cdl_pro/core/errors/error.dart';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/core/utils/secure_storage_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'profile_state.dart';
import 'provie_event.dart';

class ProfileBloc extends Bloc<AbstractProfileEvent, ProfileState> {
  StreamSubscription<User?>? _authSubscription;
  bool _closing = false;
  String? _password;
  final FirebaseAuth _auth;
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
    FirebaseFirestore? firestore,
    SecureStorageService? storage,
    bool initializeOnCreate = false,
  }) : _prefs = prefs,
       _auth = auth ?? FirebaseAuth.instance,
       firebaseStore = firestore ?? FirebaseFirestore.instance,
       _storage = storage ?? SecureStorageService(),
       super(const ProfileState()) {
    on<SignInWithEmailAndPassword>(_signInWithEmailAndPassword);
    on<InitializeProfile>(_initializeProfile);
    on<UpdateProfile>(_updateProfile);
    on<SignUpWithEmailAndPassword>(_signUpWithEmailAndPassword);
    on<SignInWithGoogle>(_signInWithGoogle);
    on<SignInWithAppleEvent>(_signInWithApple);
    on<SignOut>(_signOut);
    on<DeleteAccount>(_deleteAccount);
    on<RememberMeChanged>(_onRememberMeChanged);
    on<TogglePasswordVisibility>(_togglePasswordVisibility);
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

  Future<void> _togglePasswordVisibility(
    TogglePasswordVisibility event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(obscurePassword: !state.obscurePassword));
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
    emit(state.copyWith(isLoading: true, clearError: true));

    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: event.email,
        password: event.password,
      );

      await firebaseStore.collection('users').doc(cred.user?.uid).set({
        'email': event.email,
        'createdAt': FieldValue.serverTimestamp(),
      });

      emit(
        state.copyWith(user: cred.user, isLoading: false, errorMessage: null),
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

  Future<void> _signInWithGoogle(
    SignInWithGoogle event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true));

    try {
      final googleSignIn = GoogleSignIn.instance;
      await googleSignIn.initialize();

      late final GoogleSignInAccount googleUser;
      try {
        googleUser = await googleSignIn.authenticate();
      } on Exception catch (e) {
        reportFailure('Google authentication', e);
        emit(state.copyWith(isLoading: false));
        return;
      }

      final idToken = googleUser.authentication.idToken;
      if (idToken == null) {
        emit(state.copyWith(isLoading: false));
        return;
      }

      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final userCredential = await _auth.signInWithCredential(credential);

      // При первом входе создаём документ
      if (userCredential.additionalUserInfo?.isNewUser ?? false) {
        await firebaseStore
            .collection('users')
            .doc(userCredential.user?.uid)
            .set({
              'email': userCredential.user?.email,
              'createdAt': FieldValue.serverTimestamp(),
            });
      }

      emit(
        state.copyWith(
          user: userCredential.user,
          isLoading: false,
          errorMessage: null,
        ),
      );

      add(UpdateProfile(userCredential.user));
    } on FirebaseAuthException catch (e) {
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: FirebaseErrorHandler.fromCode(e.code),
        ),
      );
    } catch (e) {
      reportFailure('Google sign-in', e);
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: FirebaseAuthErrorType.unknown,
        ),
      );
    }
  }

  Future<void> _signInWithApple(
    SignInWithAppleEvent event,
    Emitter<ProfileState> emit,
  ) async {
    emit(state.copyWith(isLoading: true, clearError: true, lastEvent: event));

    try {
      // Проверка платформы
      if (!Platform.isIOS) {
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: FirebaseAuthErrorType.unknown,
          ),
        );
        return;
      }

      // Получение учетных данных Apple
      final appleCredential = await SignInWithApple.getAppleIDCredential(
        scopes: [
          AppleIDAuthorizationScopes.email,
          AppleIDAuthorizationScopes.fullName,
        ],
      );

      // Проверка токена
      if (appleCredential.identityToken == null) {
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: FirebaseAuthErrorType.userNotFound,
          ),
        );
        return;
      }

      // Создание учетных данных Firebase
      final oauthCredential = OAuthProvider("apple.com").credential(
        idToken: appleCredential.identityToken,
        accessToken: appleCredential.authorizationCode,
      );

      // Аутентификация в Firebase
      final userCred = await _auth.signInWithCredential(oauthCredential);
      final user = userCred.user;

      if (user == null) {
        emit(
          state.copyWith(
            isLoading: false,
            errorMessage: FirebaseAuthErrorType.userNotFound,
          ),
        );
        return;
      }

      // Обработка нового пользователя
      if (userCred.additionalUserInfo?.isNewUser ?? false) {
        final email = appleCredential.email ?? user.email;
        final displayName =
            appleCredential.givenName != null
                ? '${appleCredential.givenName} ${appleCredential.familyName ?? ''}'
                    .trim()
                : null;

        // Сохранение данных пользователя
        final userData = {
          'email': email,
          'emailVerified': true,
          'isEmailHidden': appleCredential.email == null,
          'authProvider': 'apple.com',
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        };

        if (displayName != null) {
          userData['displayName'] = displayName;
          await user.updateDisplayName(displayName);
        }

        await firebaseStore
            .collection('users')
            .doc(user.uid)
            .set(userData, SetOptions(merge: true));
      }

      // Успешное завершение
      emit(
        state.copyWith(
          user: user,
          isLoading: false,
          errorMessage: null,
          lastEvent: event,
        ),
      );

      add(UpdateProfile(user));
    } on SignInWithAppleAuthorizationException catch (e) {
      // Ошибка авторизации Apple
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage:
              e.code == AuthorizationErrorCode.canceled
                  ? null
                  : FirebaseAuthErrorType.unknown,
          lastEvent: event,
        ),
      );
    } on FirebaseAuthException catch (e) {
      // Ошибка Firebase Auth
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: FirebaseErrorHandler.fromCode(e.code),
          lastEvent: event,
        ),
      );
    } catch (e) {
      // Неизвестная ошибка
      reportFailure('Apple sign-in', e);
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: FirebaseAuthErrorType.unknown,
          lastEvent: event,
        ),
      );
    }
  }

  Future<void> _updateProfile(
    UpdateProfile event,
    Emitter<ProfileState> emit,
  ) async {
    emit(
      state.copyWith(
        user: event.user,
        clearUser: event.user == null,
        isLoading: false,
        clearError: true,
      ),
    );
  }

  Future<void> _signOut(SignOut event, Emitter<ProfileState> emit) async {
    emit(
      ProfileState(
        user: null,
        isLoading: false,
        errorMessage: null,
        isNewUser: false,
        rememberMe: state.rememberMe,
        // ❗️ сохраняем поля
      ),
    );

    try {
      await _auth.signOut();
      await _storage.deleteToken();

      // Явно устанавливаем user в null
      emit(
        ProfileState(
          user: null,
          isLoading: false,
          errorMessage: null,
          isNewUser: false,
          rememberMe: state.rememberMe,
        ),
      );

      // Добавляем явный вызов UpdateProfile(null)
      add(UpdateProfile(null));
    } catch (e) {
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
    emit(state.copyWith(isLoading: true));

    try {
      final user = _auth.currentUser;
      if (user != null) {
        // 1. Удаляем данные пользователя
        await firebaseStore.collection('users').doc(user.uid).delete();

        // 2. Удаляем аккаунт в Firebase
        await user.delete();

        // 3. Удаляем токен
        await _storage.deleteToken();

        await _prefs.remove(_kRememberMeKey);
        await _prefs.remove(_kEmailKey);
        await _savePassword(null);

        // 4. Явный выход из системы
        await _auth.signOut();

        // 5. Полный сброс состояния БЕЗ lastEvent
        emit(
          const ProfileState(
            user: null,
            isLoading: false,
            errorMessage: null,
            isNewUser: false,
          ),
        );
      }
    } catch (e) {
      reportFailure('Delete account', e);
      emit(
        state.copyWith(
          isLoading: false,
          errorMessage: FirebaseAuthErrorType.unknown,
        ),
      );
    }
  }
}
