import 'package:flutter_bloc/flutter_bloc.dart';

enum AccountSection { overview, progress, attempts }

class AccountNavigation extends Cubit<AccountSection> {
  AccountNavigation() : super(AccountSection.overview);
  void open(AccountSection section) => emit(section);
  bool back() {
    if (state == AccountSection.overview) return false;
    emit(AccountSection.overview);
    return true;
  }
}
