import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/version_service.dart';
import 'package:cdl_pro/core/utils/version_update_banner.dart';
import 'package:cdl_pro/generated/codegen_loader.g.dart';
import 'package:cdl_pro/presentation/blocs/update_cubit.dart';
import 'package:dio/dio.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart'
    show debugDefaultTargetPlatformOverride;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Store extends Fake implements VersionService {
  int checks = 0;
  String? deferred;
  bool succeeds = false;
  @override
  Future<String?> availableUpdate() async {
    checks++;
    return '1.0.24';
  }

  @override
  Future<void> remindLater(String version) async {
    deferred = version;
  }

  @override
  Future<bool> openStore() async => succeeds;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const play = MethodChannel('cdl_pro/play_updates');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  Object lookup(String version) => {
    'results': [
      {
        'trackId': 6748422642,
        'bundleId': 'com.darulasar.cdlProApp',
        'version': version,
      },
    ],
  };
  late Object payload;
  late DateTime now;
  late VersionService service;
  late SharedPreferences prefs;
  late Dio dio;
  late int requests;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    await EasyLocalization.ensureInitialized();
    PackageInfo.setMockInitialValues(
      appName: 'CDL Pro',
      packageName: 'com.darulasar.cdlProApp',
      version: '1.0.23',
      buildNumber: '46',
      buildSignature: '',
    );
    now = DateTime.utc(2026, 1, 1);
    requests = 0;
    dio =
        Dio()
          ..interceptors.add(
            InterceptorsWrapper(
              onRequest: (options, handler) {
                requests++;
                handler.resolve(
                  Response(
                    requestOptions: options,
                    statusCode: 200,
                    data: payload,
                  ),
                );
              },
            ),
          );
    service = VersionService(dio, prefs, clock: () => now);
  });
  tearDown(() {
    messenger.setMockMethodCallHandler(play, null);
    debugDefaultTargetPlatformOverride = null;
    dio.close();
  });
  test('older remote version never prompts a newer installation', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    payload = jsonEncode(lookup('1.0.22'));
    expect(await service.availableUpdate(), isNull);
    expect(requests, 1);
  });
  test('compares stable versions numerically and rejects invalid releases', () {
    for (final version in [
      '1.0.23',
      '1.0.9',
      '0.99.99',
      '1.0.24-beta',
      '1.1',
      'garbage',
    ]) {
      expect(VersionService.isNewer(version, '1.0.23'), isFalse);
    }
    for (final version in ['1.0.100', '1.1.0', '2.0.0']) {
      expect(VersionService.isNewer(version, '1.0.23'), isTrue);
    }
  });
  test(
    'Google Play uses the available build code and skips JSON requests',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      int? code;
      messenger.setMockMethodCallHandler(play, (call) async {
        expect(call.method, 'availableVersionCode');
        return code;
      });
      for (final value in [null, 45, 46]) {
        code = value;
        expect(await service.availableUpdate(), isNull);
      }
      code = 47;
      expect(await service.availableUpdate(), '47');
      await service.remindLater('47');
      expect(await service.availableUpdate(), isNull);
      code = 48;
      expect(await service.availableUpdate(), '48');
      expect(requests, 0);
    },
  );
  test('unavailable Google Play never blocks a session', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    messenger.setMockMethodCallHandler(
      play,
      (_) => throw PlatformException(code: 'play_unavailable'),
    );
    expect(await service.availableUpdate(), isNull);
    expect(requests, 0);
  });
  test('App Store must match both the app ID and the bundle', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    payload = {
      'results': [
        {'trackId': 6748422642, 'bundleId': 'wrong', 'version': '9.0.0'},
        {
          'trackId': 1,
          'bundleId': 'com.darulasar.cdlProApp',
          'version': '9.0.0',
        },
      ],
    };
    expect(await service.availableUpdate(), isNull);
    payload = lookup('1.0.24');
    expect(await service.availableUpdate(), '1.0.24');
  });
  test('snooze persists for seven days and only for that release', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    payload = lookup('1.0.24');
    await service.remindLater('1.0.24');
    final restarted = VersionService(dio, prefs, clock: () => now);
    now = now.add(const Duration(days: 6));
    expect(await restarted.availableUpdate(), isNull);
    payload = lookup('1.0.25');
    expect(await restarted.availableUpdate(), '1.0.25');
    payload = lookup('1.0.24');
    now = now.add(const Duration(days: 1));
    expect(await restarted.availableUpdate(), '1.0.24');
  });
  test('offline or malformed store response never blocks use', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    for (final data in [
      'invalid json',
      [],
      {'results': 5},
    ]) {
      payload = data;
      expect(await service.availableUpdate(), isNull);
    }
    dio.interceptors.clear();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest:
            (o, h) => h.reject(
              DioException.connectionTimeout(
                timeout: Duration.zero,
                requestOptions: o,
              ),
            ),
      ),
    );
    expect(await service.availableUpdate(), isNull);
  });
  for (final lang in CodegenLoader.mapLocales.keys) {
    testWidgets('optional prompt on home, $lang', (tester) async {
      final store = _Store();
      final cubit = UpdateCubit(store);
      addTearDown(cubit.close);
      final locale = Locale(lang);
      final strings = CodegenLoader.mapLocales[lang]!;
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 568);
      addTearDown(tester.view.reset);
      final active = ValueNotifier(false);
      addTearDown(active.dispose);
      await tester.pumpWidget(
        EasyLocalization(
          supportedLocales: [locale],
          startLocale: locale,
          saveLocale: false,
          path: 'assets/translations',
          assetLoader: const CodegenLoader(),
          child: Builder(
            builder:
                (c) => MaterialApp(
                  locale: c.locale,
                  localizationsDelegates: c.localizationDelegates,
                  supportedLocales: c.supportedLocales,
                  theme: ThemeData(
                    extensions: [
                      lang == 'en' ? StudyTheme.dark : StudyTheme.light,
                    ],
                  ),
                  builder:
                      (c, child) => MediaQuery(
                        data: MediaQuery.of(c).copyWith(
                          textScaler: TextScaler.linear(lang == 'uk' ? 2 : 1),
                        ),
                        child: child!,
                      ),
                  home: Scaffold(
                    body: BlocProvider.value(
                      value: cubit,
                      child: ValueListenableBuilder<bool>(
                        valueListenable: active,
                        builder:
                            (_, value, _) => VersionUpdateBanner(active: value),
                      ),
                    ),
                  ),
                ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(store.checks, 0);
      active.value = true;
      await tester.pumpAndSettle();
      expect(find.byType(UpdateDialog), findsOneWidget);
      Future<void> tap(String key) async {
        final button = find.text(strings[key] as String);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pumpAndSettle();
      }

      if (lang == 'en') {
        await tap('updateNow');
        expect(
          find.text(strings['updateStoreError'] as String),
          findsOneWidget,
        );
        store.succeeds = true;
        await tap('updateNow');
      } else if (lang == 'es') {
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      } else {
        await tap('later');
      }
      expect(find.byType(UpdateDialog), findsNothing);
      expect(store.deferred, '1.0.24');
      expect(store.checks, 1);
      expect(tester.takeException(), isNull);
    });
  }
}
