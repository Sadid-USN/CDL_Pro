import 'dart:convert';
import 'dart:io';

import 'package:cdl_pro/core/config/app_wrapper/localization_wrapper.dart';
import 'package:cdl_pro/core/extensions/app_language_ext.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('all supported languages have matching UI keys', () async {
    final expected = AppLanguage.values.map((language) => language.locale);
    expect(LocalizationWrapper.locales, unorderedEquals(expected));
    final keys =
        (jsonDecode(await rootBundle.loadString('assets/translations/en.json'))
                as Map)
            .keys;
    for (final locale in expected) {
      final strings =
          jsonDecode(
                await rootBundle.loadString('assets/translations/$locale.json'),
              )
              as Map;
      expect(strings.keys, unorderedEquals(keys), reason: locale.toString());
      expect(strings['question'], contains('{questionNumber}'));
    }
  });

  testWidgets('all 38 SVG assets decode and render at two sizes and tints', (
    tester,
  ) async {
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final paths = manifest.listAssets().where(
      (p) => p.startsWith('assets/svg/icons/') && p.endsWith('.svg'),
    );
    expect(paths, hasLength(38));
    for (final size in [24.0, 48.0]) {
      for (final color in [const Color(0xff202234), const Color(0xfff2f1f8)]) {
        await tester.pumpWidget(
          Directionality(
            textDirection: TextDirection.ltr,
            child: Wrap(
              children: [
                for (final path in paths)
                  SvgPicture.asset(
                    path,
                    width: size,
                    height: size,
                    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
                  ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.byType(SvgPicture), findsNWidgets(38));
      }
    }
  });
  test('no references to retired asset directories', () {
    for (final file in [
      ...Directory('lib')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart')),
      File('pubspec.yaml'),
    ]) {
      expect(
        RegExp(
          r'assets/(?:(?:images|icons|svgs|lottie)/|branding/(?:truck\.png|home_mark\.svg))',
        ).hasMatch(file.readAsStringSync()),
        isFalse,
        reason: file.path,
      );
    }
  });
}
