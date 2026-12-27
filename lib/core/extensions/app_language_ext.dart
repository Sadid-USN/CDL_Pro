import 'dart:ui';
import 'package:cdl_pro/core/utils/enums.dart';

extension AppLanguageExt on AppLanguage {
  String get code {
    switch (this) {
      case AppLanguage.english:
        return 'en';
      case AppLanguage.russian:
        return 'ru';
      case AppLanguage.ukrainian:
        return 'uk';
      case AppLanguage.spanish:
        return 'es';
    }
  }

  String get nativeName {
    switch (this) {
      case AppLanguage.english:
        return 'English';
      case AppLanguage.russian:
        return 'Русский';
      case AppLanguage.ukrainian:
        return 'Українська';
      case AppLanguage.spanish:
        return 'Español';
    }
  }

  Locale get locale => Locale(code);
}
