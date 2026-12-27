import 'package:flutter_bloc/flutter_bloc.dart';

enum AuthView { login, registration }

class AuthFormCubit extends Cubit<AuthView> {
  AuthFormCubit() : super(AuthView.login);
  void register() => emit(AuthView.registration);
  bool back() {
    if (state == AuthView.login) return false;
    emit(AuthView.login);
    return true;
  }
}
