import 'package:cdl_pro/generated/codegen_loader.g.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';

const categoryLabels = {
  'general_knowledge': (LocaleKeys.generalKnowledge, AppLogos.generalKnowledge),
  'combination': (LocaleKeys.combination, AppLogos.combination),
  'airBrakes': (LocaleKeys.airBrakes, AppLogos.airBrakes),
  'tanker': (LocaleKeys.tanker, AppLogos.tanker),
  'doubleAndTriple': (LocaleKeys.doubleAndTriple, AppLogos.doubleAndTriple),
  'hazMat': (LocaleKeys.hazMat, AppLogos.hazMat),
};

String englishCategoryTitle(String category) =>
    CodegenLoader.mapLocales['en']![categoryLabels[category]!.$1] as String;
