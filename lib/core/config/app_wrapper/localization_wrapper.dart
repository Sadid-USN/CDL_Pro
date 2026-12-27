import 'package:cdl_pro/core/extensions/app_language_ext.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class LocalizationWrapper extends StatelessWidget {
  static final locales = AppLanguage.values
      .map((language) => language.locale)
      .toList(growable: false);
  final Widget child;

  const LocalizationWrapper({required this.child, super.key});

  @override
  Widget build(BuildContext context) {
    return EasyLocalization(
      startLocale: const Locale('en'),
      fallbackLocale: const Locale('en'),
      saveLocale: true,
      supportedLocales: locales,
      path: 'assets/translations',
      child: child,
    );
  }
}
