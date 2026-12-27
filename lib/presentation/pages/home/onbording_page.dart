import 'dart:math' as math;
import 'package:auto_route/auto_route.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/onboarding/onboarding.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'quiz/category_labels.dart';
import 'truck_scene.dart';

enum _Step {
  welcome(LocaleKeys.welcomeTitle, LocaleKeys.welcomeBody),
  practice(LocaleKeys.startTitle, LocaleKeys.startBody),
  progress(LocaleKeys.registerTitle, LocaleKeys.registerBody);

  const _Step(this.title, this.body);
  final String title, body;
}

@RoutePage()
class OnBoardingPage extends HookWidget {
  const OnBoardingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = usePageController();
    final index = useState(0);
    final colors = StudyTheme.of(context);
    final reduced = MediaQuery.disableAnimationsOf(context);
    final last = index.value == _Step.values.length - 1;
    final finish = context.read<OnboardingCubit>().completeOnboarding;
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 22),
                  child: Row(
                    children: [
                      Expanded(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text.rich(
                              TextSpan(
                                text: 'CDL ',
                                children: [
                                  TextSpan(
                                    text: 'PRO',
                                    style: TextStyle(color: colors.accent),
                                  ),
                                ],
                              ),
                              textScaler: TextScaler.noScaling,
                              style: TextStyle(
                                inherit: false,
                                color: colors.text,
                                fontWeight: FontWeight.w900,
                                fontSize: 22,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      if (!last)
                        Flexible(
                          flex: 2,
                          child: Align(
                            alignment: Alignment.centerRight,
                            child: StudyAction(
                              onTap: finish,
                              child: Center(
                                widthFactor: 1,
                                child: Text(
                                  LocaleKeys.skipButton.tr(),
                                  style: TextStyle(
                                    inherit: false,
                                    color: colors.muted,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        const SizedBox(height: 48),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: controller,
                    itemCount: _Step.values.length,
                    onPageChanged: (value) => index.value = value,
                    itemBuilder: (_, i) => _Slide(_Step.values[i]),
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final step in _Step.values)
                      AnimatedContainer(
                        duration:
                            reduced
                                ? Duration.zero
                                : const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                        height: 7,
                        width: step.index == index.value ? 28 : 7,
                        margin: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(6),
                          color:
                              step.index == index.value
                                  ? colors.accent
                                  : colors.outline,
                        ),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 18, 22, 16),
                  child: StudyPrimaryButton(
                    title:
                        (last ? LocaleKeys.doneButton : LocaleKeys.next).tr(),
                    trailing: StudyIcon(
                      last ? AppLogos.correct : AppLogos.arrowRight,
                      StudyTheme.buttonText,
                    ),
                    onTap: () {
                      if (last) {
                        finish();
                        return;
                      }
                      if (reduced) {
                        controller.jumpToPage(index.value + 1);
                        return;
                      }
                      controller.animateToPage(
                        index.value + 1,
                        duration: const Duration(milliseconds: 340),
                        curve: Curves.easeOutCubic,
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Slide extends StatelessWidget {
  const _Slide(this.step);
  final _Step step;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    return LayoutBuilder(
      builder: (_, box) {
        final size = math.min(
          box.maxWidth - 44,
          math.max(180.0, box.maxHeight * .59),
        );
        return SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(32),
                  child: ColoredBox(
                    color: StudyTheme.dark.background,
                    child: SizedBox(
                      width: size,
                      height: size * .88,
                      child: ExcludeSemantics(
                        child: switch (step) {
                          _Step.welcome => const TruckScene(),
                          _Step.practice => const _StudyArt(progress: false),
                          _Step.progress => const _StudyArt(progress: true),
                        },
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 28, 22, 12),
                  child: Semantics(
                    header: true,
                    child: Text(
                      step.title.tr(),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        inherit: false,
                        color: colors.text,
                        fontWeight: FontWeight.w900,
                        fontSize: 32,
                        height: 1.1,
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 0, 28, 20),
                  child: Text(
                    step.body.tr(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      inherit: false,
                      color: colors.muted,
                      fontSize: 17,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _StudyArt extends StatelessWidget {
  const _StudyArt({required this.progress});
  final bool progress;
  @override
  Widget build(BuildContext context) {
    const colors = StudyTheme.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          radius: .72,
          colors: [colors.heroStart, colors.background],
        ),
      ),
      child: FittedBox(
        child: SizedBox(
          width: 360,
          height: 316,
          child: Stack(
            alignment: Alignment.center,
            children: [
              for (final diameter in [176.0, 260.0, 344.0])
                Container(
                  width: diameter,
                  height: diameter,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.outline),
                  ),
                ),
              if (progress) ...[
                Container(
                  width: 162,
                  height: 162,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: StudyTheme.action,
                  ),
                  alignment: Alignment.center,
                  child: const StudyIcon(
                    AppLogos.profile,
                    StudyTheme.buttonText,
                    size: 88,
                  ),
                ),
                Positioned(
                  right: 89,
                  bottom: 72,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.background,
                      shape: BoxShape.circle,
                    ),
                    child: StudyIcon(
                      AppLogos.correct,
                      colors.success,
                      size: 56,
                    ),
                  ),
                ),
              ] else
                Transform.rotate(
                  angle: -.1,
                  child: SizedBox(
                    width: 270,
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        for (final entry in categoryLabels.values)
                          Container(
                            width: 78,
                            height: 82,
                            decoration: colors.panel(gradient: colors.hero),
                            alignment: Alignment.center,
                            child: StudyIcon(entry.$2, colors.accent, size: 44),
                          ),
                      ],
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
