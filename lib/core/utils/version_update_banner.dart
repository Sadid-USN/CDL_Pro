import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/update_cubit.dart';
import 'package:cdl_pro/presentation/pages/home/launch_intro.dart';
import 'package:cdl_pro/presentation/pages/home/practice_card.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class VersionUpdateBanner extends HookWidget {
  const VersionUpdateBanner({super.key, required this.active});
  final bool active;

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<UpdateCubit>();
    final lifecycle = useAppLifecycleState();
    final ready =
        active &&
        LaunchIntro.completeOf(context) &&
        ModalRoute.isCurrentOf(context) != false &&
        (lifecycle == null || lifecycle == AppLifecycleState.resumed);
    useEffect(() {
      if (!ready) return null;
      var cancelled = false;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (cancelled || !context.mounted) return;
        await cubit.check();
        if (cancelled ||
            !context.mounted ||
            ModalRoute.of(context)?.isCurrent == false) {
          return;
        }
        await cubit.present(
          (version) => showDialog<void>(
            context: context,
            builder:
                (_) =>
                    UpdateDialog(version: version, openStore: cubit.openStore),
          ),
        );
      });
      return () => cancelled = true;
    }, [ready, cubit, cubit.state]);
    return const SizedBox.shrink();
  }
}

class UpdateDialog extends HookWidget {
  const UpdateDialog({
    super.key,
    required this.version,
    required this.openStore,
  });
  final String version;
  final Future<bool> Function() openStore;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final busy = useState(false);
    final failed = useState(false);
    void close() {
      if (ModalRoute.of(context)?.isCurrent == true) Navigator.pop(context);
    }

    Future<void> update() async {
      if (busy.value) return;
      busy.value = true;
      final opened = await openStore();
      if (!context.mounted) return;
      busy.value = false;
      if (opened) {
        close();
      } else {
        failed.value = true;
      }
    }

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      backgroundColor: colors.background,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: colors.outline),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DecoratedBox(
                decoration: colors.panel(radius: 20, gradient: colors.hero),
                child: TruckBannerContent(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CDL PRO',
                        style: TextStyle(
                          inherit: false,
                          color: colors.accent,
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        int.tryParse(version) != null ? 'Google Play' : version,
                        style: TextStyle(
                          inherit: false,
                          color: colors.text,
                          fontSize: 26,
                          height: 1.13,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                context.tr(LocaleKeys.updateAvailable),
                textAlign: TextAlign.center,
                style: TextStyle(
                  inherit: false,
                  color: colors.text,
                  fontWeight: FontWeight.w800,
                  fontSize: 21,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 18),
                child: Text(
                  context.tr(LocaleKeys.updateMessage),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    inherit: false,
                    color: colors.muted,
                    fontSize: 16,
                    height: 1.4,
                  ),
                ),
              ),
              if (failed.value)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      context.tr(LocaleKeys.updateStoreError),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        inherit: false,
                        color: colors.error,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ),
              StudyPrimaryButton(
                title: context.tr(LocaleKeys.updateNow),
                onTap: busy.value ? null : update,
              ),
              const SizedBox(height: 10),
              StudyOutlineButton(
                title: context.tr(LocaleKeys.later),
                onTap: close,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
