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

  static Future<void> contactUs() async {
    const email = 'ulamuyaman@gmail.com';
    const subject = 'App Support';

    final gmailUrl = Uri(
      scheme: 'https',
      host: 'mail.google.com',
      path: '/mail/u/0/',
      queryParameters: {'view': 'cm', 'fs': '1', 'to': email, 'su': subject},
    );

    final mailtoUrl = Uri(
      scheme: 'mailto',
      path: email,
      queryParameters: {'subject': subject},
    );

    try {
      await launchUrl(gmailUrl, mode: LaunchMode.externalApplication);
    } catch (e) {
      reportFailure('Open support email', e);
      await launchUrl(mailtoUrl, mode: LaunchMode.externalApplication);
    }
  }
}
