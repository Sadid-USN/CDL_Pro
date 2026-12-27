import 'package:cdl_pro/presentation/blocs/inspection_speech_cubit.dart';
import 'quiz_listen_button.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'auth_reminder_banner.dart';
import 'catalog_header.dart';
import 'progress_bar.dart';
import 'quiz_options.dart';

class QuizContent extends HookWidget {
  const QuizContent({
    super.key,
    required this.title,
    required this.blockLabel,
    required this.state,
    required this.actions,
    required this.onExit,
  });
  final String title, blockLabel;
  final QuizLoadedState state;
  final Widget actions;
  final VoidCallback onExit;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final muted = TextStyle(
      inherit: false,
      color: colors.muted,
      fontSize: 14,
      height: 1.25,
    );
    final reduced = MediaQuery.disableAnimationsOf(context);
    final scroll = useScrollController(keepScrollOffset: false);
    useEffect(() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && scroll.hasClients && scroll.offset != 0) {
          scroll.jumpTo(0);
        }
      });
      return null;
    }, [state.question.id]);
    final header = CatalogHeader(
      title: title,
      onBack:
          state.currentPage == 0
              ? onExit
              : () =>
                  context.read<CDLTestsBloc>().add(PreviousQuestionsEvent()),
      trailing: StudyAction(
        label: context.tr(LocaleKeys.exit),
        onTap: onExit,
        decoration: colors.panel(radius: 15),
        child: Center(child: StudyIcon(AppLogos.close, colors.muted)),
      ),
    );
    final footer = Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
      child: actions,
    );
    final speech = useMemoized(
      () => InspectionSpeechCubit(useRecordings: false),
    );
    useEffect(() => speech.close, [speech]);
    final lifecycle = useAppLifecycleState();
    final current = ModalRoute.isCurrentOf(context);
    final enabled = TickerMode.valuesOf(context).enabled;
    useEffect(() => speech.stop, [
      speech,
      state.question.id,
      state.confirmedOption,
      state.restartCount,
      context.locale,
      current,
      lifecycle,
      enabled,
    ]);
    return BlocProvider.value(
      value: speech,
      child: LayoutBuilder(
        builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
          final pin =
              box.maxHeight > 410 * scale && box.maxWidth >= 285 * scale;
          return Column(
            children: [
              if (pin) header,
              Expanded(
                child: SingleChildScrollView(
                  controller: scroll,
                  primary: false,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!pin) header,
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              [
                                blockLabel,
                                context.tr(LocaleKeys.practiceMode),
                              ].join(' · '),
                              style: muted,
                            ),
                            const SizedBox(height: 12),
                            ProgressBar(state: state),
                            const AuthReminderBanner(),
                            const SizedBox(height: 18),
                            TweenAnimationBuilder<double>(
                              key: ValueKey(state.question.id),
                              tween: Tween(begin: 0, end: 1),
                              duration:
                                  reduced
                                      ? Duration.zero
                                      : const Duration(milliseconds: 210),
                              curve: Curves.easeOutCubic,
                              builder:
                                  (_, value, child) => Opacity(
                                    opacity: value,
                                    child: Transform.translate(
                                      offset: Offset(0, 9 * (1 - value)),
                                      child: child,
                                    ),
                                  ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: Semantics(
                                          header: true,
                                          child: Text(
                                            state.question.question,
                                            style: TextStyle(
                                              inherit: false,
                                              color: colors.text,
                                              fontSize: 21,
                                              height: 1.26,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      QuizListenButton(
                                        text: state.question.question,
                                      ),
                                    ],
                                  ),
                                  BlocSelector<
                                    InspectionSpeechCubit,
                                    InspectionSpeechState,
                                    bool
                                  >(
                                    selector:
                                        (s) =>
                                            s.status ==
                                            SpeechStatus.unavailable,
                                    builder:
                                        (context, unavailable) =>
                                            unavailable
                                                ? Semantics(
                                                  liveRegion: true,
                                                  child: Text(
                                                    context.tr(
                                                      LocaleKeys.airUnavailable,
                                                    ),
                                                    style: muted,
                                                  ),
                                                )
                                                : const SizedBox.shrink(),
                                  ),
                                  if (state.confirmedOption == null) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      context.tr(LocaleKeys.chooseOption),
                                      style: muted,
                                    ),
                                  ],
                                  const SizedBox(height: 14),
                                  QuizOptions(
                                    question: state.question,
                                    confirmed: state.confirmedOption,
                                    pending: state.pendingOption,
                                    onSelect:
                                        (key) =>
                                            context.read<CDLTestsBloc>().add(
                                              SelectOptionEvent(
                                                state.question.id,
                                                key,
                                              ),
                                            ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!pin) footer,
                    ],
                  ),
                ),
              ),
              if (pin) footer,
            ],
          );
        },
      ),
    );
  }
}
