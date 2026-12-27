import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/app_version_util.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:get_it/get_it.dart';
import 'package:talker_flutter/talker_flutter.dart';

class VersionFooter extends HookWidget {
  const VersionFooter({super.key});
  static const _unlockTaps = 5;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final version = useFuture(useMemoized(AppVersionUtil.getAppVersion));
    final taps = useRef(0);
    final active = TickerMode.valuesOf(context).enabled;
    final lifecycle = useAppLifecycleState();
    final current = ModalRoute.isCurrentOf(context);
    useEffect(() {
      taps.value = 0;
      return null;
    }, [active, current, lifecycle]);
    final label = Text(
      '${context.tr(LocaleKeys.version)} ${version.data ?? '…'}',
      textAlign: TextAlign.center,
      style: TextStyle(
        inherit: false,
        color: colors.muted,
        fontSize: 14,
        fontWeight: FontWeight.w600,
      ),
    );
    if (!kDebugMode) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Center(heightFactor: 1, child: label),
      );
    }
    return StudyAction(
      key: const ValueKey('versionFooter'),
      onTap: () {
        if (++taps.value != _unlockTaps) return;
        taps.value = 0;
        Navigator.of(context, rootNavigator: true).push(
          PageRouteBuilder<void>(
            pageBuilder:
                (context, _, __) =>
                    _DiagnosticsHost(onClose: () => Navigator.pop(context)),
          ),
        );
      },
      child: Center(heightFactor: 1, child: label),
    );
  }
}

// Talker 5.4 uses the extracted Flutter Material library. Keep its localizations
// and dialogs scoped to diagnostics while the main app uses the SDK widgets.
class _DiagnosticsHost extends HookWidget {
  const _DiagnosticsHost({required this.onClose});
  final VoidCallback onClose;
  @override
  Widget build(BuildContext context) {
    final navigator = useMemoized(() => GlobalKey<NavigatorState>());
    return NavigatorPopHandler<void>(
      onPopWithResult: (_) => navigator.currentState?.pop(),
      child: MaterialApp(
        navigatorKey: navigator,
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark(),
        home: TalkerScreen(
          talker: GetIt.I<Talker>(),
          appBarLeading: BackButton(onPressed: onClose),
        ),
      ),
    );
  }
}
