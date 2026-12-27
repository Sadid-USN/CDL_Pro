import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';

abstract class AbstractProfileEvent extends Equatable {
  const AbstractProfileEvent();

  @override
  List<Object?> get props => [];
}

class ResetAuthError extends AbstractProfileEvent {
  const ResetAuthError();

  @override
  List<Object?> get props => [];
}

class RememberMeChanged extends AbstractProfileEvent {
  final bool rememberMe;
  final String? email;
  final String? password;

  const RememberMeChanged({
    required this.rememberMe,
    this.email,
    this.password,
  });

  @override
  List<Object?> get props => [rememberMe, email, password];
}

class DeleteAccount extends AbstractProfileEvent {}

class SignInWithEmailAndPassword extends AbstractProfileEvent {
  final String email;
  final String password;

  const SignInWithEmailAndPassword(this.email, this.password);

  @override
  List<Object?> get props => [email, password];
}

class SignUpWithEmailAndPassword extends AbstractProfileEvent {
  final String email;
  final String password;

  final String name;
  const SignUpWithEmailAndPassword(
    this.email,
    this.password, {
    required this.name,
  });

  @override
  List<Object?> get props => [email, password, name];
}

class RequestPasswordReset extends AbstractProfileEvent {
  const RequestPasswordReset(this.email);
  final String email;
  @override
  List<Object?> get props => [email];
}

class UpdateProfile extends AbstractProfileEvent {
  final User? user;

  const UpdateProfile(this.user);

  @override
  List<Object?> get props => [user];
}

class SignOut extends AbstractProfileEvent {}

class SignInWithGoogle extends AbstractProfileEvent {}

class SignInWithAppleEvent extends AbstractProfileEvent {}

class InitializeProfile extends AbstractProfileEvent {}
