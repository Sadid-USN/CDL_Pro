import 'package:auto_route/auto_route.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:cdl_pro/router/routes.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'navigation_utils.dart';
import 'study_action.dart';

enum _Choice { restart, exit, login }

class ExitConfirmationDialog extends StatelessWidget {
  const ExitConfirmationDialog({
    super.key,
    this.resetQuizOnly = false,
    required this.guest,
  });
  final bool resetQuizOnly, guest;

  static Future<void> showAndHandle(
    BuildContext context, {
    bool resetQuizOnly = false,
  }) async {
    final bloc = context.read<CDLTestsBloc>();
    final guest = bloc.uid == null;
    final result = await showModalBottomSheet<_Choice>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle:
          MediaQuery.disableAnimationsOf(context)
              ? AnimationStyle.noAnimation
              : null,
      builder:
          (_) => ExitConfirmationDialog(
            resetQuizOnly: resetQuizOnly,
            guest: guest,
          ),
    );
    if (!context.mounted || result == null || bloc.isClosed) return;
    switch (result) {
      case _Choice.restart:
        bloc.add(const ResetQuizEvent());
      case _Choice.login:
        bloc.add(const SaveQuizProgressEvent());
        navigateToPage(
          context,
          route: const MainRoute(children: [ProfileRoute()]),
          clearStack: true,
        );
      case _Choice.exit:
        bloc.add(const SaveQuizProgressEvent());
        context.router.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    void close([_Choice? choice]) => Navigator.of(context).pop(choice);
    return Container(
      constraints: const BoxConstraints(maxWidth: 600),
      decoration: BoxDecoration(
        gradient: colors.card,
        border: Border.all(color: colors.outline),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 4,
                width: 48,
                decoration: BoxDecoration(
                  color: colors.muted.withValues(alpha: .5),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: colors.panel(highlighted: true, radius: 40),
                child: StudyIcon(
                  resetQuizOnly ? AppLogos.retry : AppLogos.pause,
                  colors.accent,
                  size: 34,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                context.tr(
                  resetQuizOnly
                      ? LocaleKeys.restartTitle
                      : LocaleKeys.quizLeaveTitle,
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  inherit: false,
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  color: colors.text,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                context.tr(
                  resetQuizOnly
                      ? LocaleKeys.restartWarning
                      : guest
                      ? LocaleKeys.dontLoseProgress
                      : LocaleKeys.quizLeaveBody,
                ),
                textAlign: TextAlign.center,
                style: TextStyle(
                  inherit: false,
                  fontSize: 16,
                  height: 1.4,
                  color: colors.muted,
                ),
              ),
              const SizedBox(height: 26),
              StudyPrimaryButton(
                title: context.tr(
                  resetQuizOnly
                      ? LocaleKeys.startAgain
                      : guest
                      ? LocaleKeys.login
                      : LocaleKeys.quizContinue,
                ),
                onTap:
                    () => close(
                      resetQuizOnly
                          ? _Choice.restart
                          : guest
                          ? _Choice.login
                          : null,
                    ),
              ),
              const SizedBox(height: 10),
              StudyOutlineButton(
                title: context.tr(
                  resetQuizOnly ? LocaleKeys.cancel : LocaleKeys.exit,
                ),
                onTap: () => close(resetQuizOnly ? null : _Choice.exit),
              ),
              if (guest && !resetQuizOnly)
                StudyAction(
                  onTap: () => close(),
                  child: Center(
                    child: Text(
                      context.tr(LocaleKeys.quizContinue),
                      style: TextStyle(
                        inherit: false,
                        fontSize: 15,
                        color: colors.text,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
