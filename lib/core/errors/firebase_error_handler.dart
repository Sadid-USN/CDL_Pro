import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';

enum FirebaseAuthErrorType {
  wrongPassword,
  userNotFound,
  emailAlreadyInUse,
  invalidEmail,
  weakPassword,
  networkError,
  tooManyRequests,
  requiresRecentLogin,
  providerUnavailable,
  providerConflict,
  unknown,
}

class FirebaseErrorHandler {
  static FirebaseAuthErrorType fromCode(String code) {
    switch (code.toLowerCase()) {
      case 'wrong-password':
        return FirebaseAuthErrorType.wrongPassword;
      case 'requires-recent-login':
        return FirebaseAuthErrorType.requiresRecentLogin;
      case 'user-not-found':
      case 'invalid-credential':
        return FirebaseAuthErrorType.userNotFound;
      case 'email-already-in-use':
        return FirebaseAuthErrorType.emailAlreadyInUse;
      case 'invalid-email':
        return FirebaseAuthErrorType.invalidEmail;
      case 'weak-password':
        return FirebaseAuthErrorType.weakPassword;
      case 'network-request-failed':
        return FirebaseAuthErrorType.networkError;
      case 'too-many-requests':
        return FirebaseAuthErrorType.tooManyRequests;
      default:
        return FirebaseAuthErrorType.unknown;
    }
  }

  static FirebaseAuthErrorType fromProviderCode(String code) => switch (code) {
    'account-exists-with-different-credential' ||
    'email-already-in-use' ||
    'credential-already-in-use' => FirebaseAuthErrorType.providerConflict,
    'operation-not-allowed' ||
    'invalid-oauth-client-id' ||
    'app-not-authorized' ||
    'unauthorized-domain' ||
    'invalid-credential' => FirebaseAuthErrorType.providerUnavailable,
    _ => fromCode(code),
  };

  static String getErrorKey(
    FirebaseAuthErrorType errorType, {
    String email = '',
  }) {
    switch (errorType) {
      case FirebaseAuthErrorType.wrongPassword:
      case FirebaseAuthErrorType.userNotFound:
        return LocaleKeys.incorrectEmailOrPassword.tr();
      case FirebaseAuthErrorType.emailAlreadyInUse:
        return LocaleKeys.emailAlreadyInUse.tr(namedArgs: {'email': email});
      case FirebaseAuthErrorType.invalidEmail:
        return LocaleKeys.invalidEmail.tr();
      case FirebaseAuthErrorType.weakPassword:
        return LocaleKeys.passwordTooShort.tr();
      case FirebaseAuthErrorType.networkError:
        return LocaleKeys.authOffline.tr();
      case FirebaseAuthErrorType.tooManyRequests:
        return LocaleKeys.authBusy.tr();
      case FirebaseAuthErrorType.requiresRecentLogin:
        return LocaleKeys.authReLogin.tr();
      case FirebaseAuthErrorType.providerUnavailable:
        return LocaleKeys.authProviderUnavailable.tr();
      case FirebaseAuthErrorType.providerConflict:
        return LocaleKeys.authProviderConflict.tr();
      case FirebaseAuthErrorType.unknown:
        return LocaleKeys.authProviderError.tr();
    }
  }
}
