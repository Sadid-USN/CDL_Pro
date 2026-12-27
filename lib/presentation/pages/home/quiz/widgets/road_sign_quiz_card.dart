import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/domain/models/models.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/inspection_speech_cubit.dart';
import 'package:cdl_pro/presentation/blocs/road_sign_bloc/road_sign.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'quiz_listen_button.dart';
import 'quiz_options.dart';
import 'road_sign_catalog.dart';
import 'study_ring.dart';

class RoadSignQuizCard extends HookWidget {
  const RoadSignQuizCard({
    super.key,
    required this.onPressed,
    required this.state,
    required this.sign,
    required this.quiz,
    required this.userAnswer,
    required this.isAnswered,
    required this.language,
  });
  final VoidCallback onPressed;
  final RoadSignState state;
  final RoadSignModel sign;
  final QuizModel quiz;
  final String? userAnswer;
  final bool isAnswered;
  final String language;

  Future<void> _restart(BuildContext context) async {
    final colors = StudyTheme.of(context);
    final reset = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder:
          (context) => Container(
            decoration: colors.panel(),
            child: SafeArea(
              top: false,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    StudyIcon(AppLogos.retry, colors.accent, size: 36),
                    const SizedBox(height: 12),
                    Text(
                      context.tr(LocaleKeys.startTheQuizOverText),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 20),
                    StudyPrimaryButton(
                      title: context.tr(LocaleKeys.confirm),
                      onTap: () => Navigator.pop(context, true),
                    ),
                    const SizedBox(height: 8),
                    StudyOutlineButton(
                      title: context.tr(LocaleKeys.cancel),
                      onTap: () => Navigator.pop(context, false),
                    ),
                  ],
                ),
              ),
            ),
          ),
    );
    if (reset == true && context.mounted) onPressed();
  }

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final speech = useMemoized(
      () => InspectionSpeechCubit(useRecordings: false),
    );
    useEffect(() => speech.close, [speech]);
    final lifecycle = useAppLifecycleState();
    final current = ModalRoute.isCurrentOf(context);
    useEffect(() => speech.stop, [
      speech,
      sign.id,
      language,
      userAnswer,
      lifecycle,
      current,
      state.completed,
    ]);
    if (state.completed) {
      return _Results(state: state, language: language, onReset: onPressed);
    }
    final total = state.signs.length;
    final pending = state.pending;
    final answered = state.answered(language);
    final question = Question(
      id: sign.id,
      question: quiz.question,
      options: quiz.options,
      correctOption: quiz.correctAnswer,
      description: quiz.explanation,
    );
    void dispatch(AbstractRoadSignEvent event) =>
        context.read<RoadSignBloc>().add(event);
    final actions = Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          if (state.currentIndex > 0) ...[
            StudyAction(
              label: context.tr(LocaleKeys.previous),
              decoration: colors.panel(radius: 16),
              onTap: () => dispatch(PreviousSignEvent()),
              child: Center(
                child: StudyIcon(AppLogos.back, colors.text, size: 21),
              ),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: StudyPrimaryButton(
              title: context.tr(
                !isAnswered
                    ? LocaleKeys.confirmAnswer
                    : state.currentIndex == total - 1 && answered == total
                    ? LocaleKeys.completeTheTest
                    : LocaleKeys.nextSign,
              ),
              enableHaptics: isAnswered,
              onTap:
                  isAnswered
                      ? () => dispatch(NextSignEvent(sign.id, language))
                      : pending == null
                      ? null
                      : () => dispatch(
                        AnswerRoadSignQuestionEvent(
                          signId: sign.id,
                          language: language,
                          selectedOption: pending,
                        ),
                      ),
            ),
          ),
        ],
      ),
    );
    return BlocProvider.value(
      value: speech,
      child: LayoutBuilder(
        builder: (context, box) {
          final pin =
              box.maxHeight > MediaQuery.textScalerOf(context).scale(300);
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    primary: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                context.tr(
                                  LocaleKeys.quizPosition,
                                  args: ['${state.currentIndex + 1}', '$total'],
                                ),
                                style: TextStyle(
                                  color: colors.muted,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            Flexible(
                              child: StudyAction(
                                onTap: () => _restart(context),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    StudyIcon(
                                      AppLogos.retry,
                                      colors.accent,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 6),
                                    Flexible(
                                      child: Text(
                                        context.tr(LocaleKeys.reset),
                                        style: TextStyle(
                                          color: colors.accent,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        LinearProgressIndicator(
                          value: answered / total,
                          backgroundColor: colors.outline,
                          color: colors.accent,
                          borderRadius: BorderRadius.circular(8),
                          minHeight: 6,
                        ),
                        const SizedBox(height: 14),
                        Container(
                          decoration: colors.panel(gradient: colors.hero),
                          padding: const EdgeInsets.all(14),
                          child: Center(
                            child: RoadSignImage(
                              sign: sign,
                              size: (box.maxHeight * .23).clamp(100, 175),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                quiz.question,
                                style: TextStyle(
                                  inherit: false,
                                  color: colors.text,
                                  fontSize: 20,
                                  height: 1.26,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            QuizListenButton(text: quiz.question),
                          ],
                        ),
                        BlocSelector<
                          InspectionSpeechCubit,
                          InspectionSpeechState,
                          bool
                        >(
                          selector: (s) => s.status == SpeechStatus.unavailable,
                          builder:
                              (context, error) =>
                                  error
                                      ? Semantics(
                                        liveRegion: true,
                                        child: Text(
                                          context.tr(LocaleKeys.airUnavailable),
                                          style: TextStyle(color: colors.muted),
                                        ),
                                      )
                                      : const SizedBox.shrink(),
                        ),
                        const SizedBox(height: 14),
                        QuizOptions(
                          question: question,
                          confirmed: userAnswer,
                          pending: pending,
                          onSelect:
                              (key) => dispatch(
                                SelectSignOption(sign.id, language, key),
                              ),
                        ),
                        if (!pin) actions,
                      ],
                    ),
                  ),
                ),
                if (pin) actions,
              ],
            ),
          );
        },
      ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({
    required this.state,
    required this.language,
    required this.onReset,
  });
  final RoadSignState state;
  final String language;
  final VoidCallback onReset;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final correct = state.correct(language), total = state.signs.length;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: colors.panel(gradient: colors.hero),
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  context.tr(LocaleKeys.quizResult),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: colors.text,
                  ),
                ),
                const SizedBox(height: 18),
                StudyRing(
                  fraction: correct / total,
                  caption: context.tr(LocaleKeys.quizAccuracy),
                ),
                const SizedBox(height: 16),
                Text(
                  '${context.tr(LocaleKeys.correctAnswers)} · $correct / $total',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: colors.text,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          StudyPrimaryButton(
            title: context.tr(LocaleKeys.listOfSigns),
            onTap:
                () => context.read<RoadSignBloc>().add(
                  const ToggleModeEvent(false),
                ),
          ),
          const SizedBox(height: 10),
          StudyOutlineButton(
            title: context.tr(LocaleKeys.quizRepeat),
            onTap: onReset,
          ),
        ],
      ),
    );
  }
}
