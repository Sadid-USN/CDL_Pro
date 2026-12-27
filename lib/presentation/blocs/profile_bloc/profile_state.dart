import 'package:cdl_pro/core/errors/error.dart';
import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'provie_event.dart';

class ProfileState extends Equatable {
  final User? user;
  final bool isLoading;
  final String? savedEmail;
  final FirebaseAuthErrorType? errorMessage;
  final bool isNewUser;
  final bool rememberMe;
  final bool resetSent;

  const ProfileState({
    this.user,
    this.savedEmail,
    this.isLoading = false,
    this.errorMessage,
    this.isNewUser = true,
    this.rememberMe = false,
    this.resetSent = false,
  });

  User? get signedInUser => user?.isAnonymous == false ? user : null;

  ProfileState copyWith({
    User? user,
    bool clearUser = false,
    bool clearError = false,
    String? savedEmail,
    bool? isLoading,
    FirebaseAuthErrorType? errorMessage,
    bool? isNewUser,
    AbstractProfileEvent? lastEvent,
    bool? rememberMe,
    bool? resetSent,
    bool? shouldClearLoginFields,
  }) {
    return ProfileState(
      savedEmail: rememberMe == false ? null : savedEmail ?? this.savedEmail,
      rememberMe: rememberMe ?? this.rememberMe,
      user: clearUser ? null : user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      isNewUser: isNewUser ?? this.isNewUser,
      resetSent: resetSent ?? (clearError ? false : this.resetSent),
    );
  }

  @override
  List<Object?> get props => [
    user?.uid,
    isLoading,
    errorMessage,
    isNewUser,
    rememberMe,
    savedEmail,
    resetSent,
  ];
}
