import 'dart:io';
import 'package:cdl_pro/core/constants/constants.dart';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:url_launcher/url_launcher.dart';

class AppLauncher {
  static Future<void> openLinkUrl(String url) async {
    try {
      final uri = Uri.parse(url);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      reportFailure('Open external link', e);
    }
  }

  static Future<void> launchStore() async {
    try {
      final url =
          Platform.isAndroid
              ? AppConstants.googlePlayUrl
              : AppConstants.appleStoreUrl;

      final uri = Uri.parse(url);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (e) {
      reportFailure('Open app store', e);
    }
  }
}
