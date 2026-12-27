import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

class VersionService {
  VersionService(this._dio, this._prefs, {DateTime Function()? clock})
    : _now = clock ?? DateTime.now;

  final Dio _dio;
  final SharedPreferences _prefs;
  final DateTime Function() _now;

  static const _play = MethodChannel('cdl_pro/play_updates');
  static const _appleId = 6748422642;
  static const reminderDelay = Duration(days: 7);
  static const _stores = {
    TargetPlatform.android:
        'https://play.google.com/store/apps/details?id=com.darulasar.cdl_pro',
    TargetPlatform.iOS: 'https://apps.apple.com/app/id$_appleId',
  };
  static final _release = RegExp(r'^\d{1,8}\.\d{1,8}\.\d{1,8}$');

  static bool isNewer(String candidate, String installed) {
    if (!_release.hasMatch(candidate) || !_release.hasMatch(installed)) {
      return false;
    }
    final next = candidate.split('.');
    final current = installed.split('.');
    for (var i = 0; i < next.length; i++) {
      final diff = int.parse(next[i]) - int.parse(current[i]);
      if (diff != 0) return diff > 0;
    }
    return false;
  }

  String get _key => 'update.reminder.${defaultTargetPlatform.name}';

  Future<String?> _playRelease(PackageInfo installed) async {
    final current = int.tryParse(installed.buildNumber);
    if (current == null) return null;
    final code = await _play
        .invokeMethod<int>('availableVersionCode')
        .timeout(const Duration(seconds: 8));
    return code != null && code > current ? code.toString() : null;
  }

  Future<String?> _appleRelease(PackageInfo installed) async {
    final response = await _dio.get<Object?>(
      'https://itunes.apple.com/lookup',
      queryParameters: {
        'id': _appleId,
        'country': PlatformDispatcher.instance.locale.countryCode ?? 'US',
      },
    );
    if (response.statusCode != 200) return null;
    final raw = response.data;
    final data = raw is String ? jsonDecode(raw) : raw;
    if (data is! Map || data['results'] is! List) return null;
    for (final row in data['results'] as List) {
      if (row is! Map ||
          row['trackId'] != _appleId ||
          row['bundleId'] != installed.packageName) {
        continue;
      }
      final version = row['version'];
      if (version is String && isNewer(version, installed.version)) {
        return version;
      }
    }
    return null;
  }

  Future<String?> availableUpdate() async {
    final platform = defaultTargetPlatform;
    if (kIsWeb || !_stores.containsKey(platform)) return null;
    try {
      final installed = await PackageInfo.fromPlatform();
      final candidate =
          platform == TargetPlatform.android
              ? await _playRelease(installed)
              : await _appleRelease(installed);
      if (candidate == null) return null;
      final saved = _prefs.getStringList(_key);
      if (saved != null && saved.length == 2 && saved.first == candidate) {
        final last = DateTime.tryParse(saved.last);
        if (last != null) {
          final age = _now().difference(last);
          if (!age.isNegative && age < reminderDelay) return null;
        }
      }
      return candidate;
    } catch (error) {
      reportFailure('Check for app update', error);
      return null;
    }
  }

  Future<void> remindLater(String version) async {
    try {
      await _prefs.setStringList(_key, [
        version,
        _now().toUtc().toIso8601String(),
      ]);
    } catch (error) {
      reportFailure('Save update reminder', error);
    }
  }

  Future<bool> openStore() async {
    final url = _stores[defaultTargetPlatform];
    if (url == null) return false;
    try {
      return await launchUrl(
        Uri.parse(url),
        mode: LaunchMode.externalApplication,
      );
    } catch (error) {
      reportFailure('Open app store', error);
      return false;
    }
  }
}
