import 'package:package_info_plus/package_info_plus.dart';
import 'diagnostics.dart';

abstract final class AppVersionUtil {
  static Future<String> getAppVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return info.buildNumber.isEmpty
          ? info.version
          : '${info.version} (${info.buildNumber})';
    } catch (error) {
      reportFailure('Read installed version', error);
      return '—';
    }
  }
}
