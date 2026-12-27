import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/date_formatters.dart';
import 'package:cdl_pro/core/utils/show_confirmation_dialog.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/domain/models/quiz_score.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'catalog_header.dart';
import 'mistake_review.dart';
import 'study_ring.dart';

class QuizOutcome extends StatelessWidget {
  const QuizOutcome({
    super.key,
    required this.state,
    required this.subtitle,
    required this.onClose,
    required this.onBack,
    required this.elapsed,
  });
  final QuizLoadedState state;
  final String subtitle;
  final VoidCallback onClose, onBack;
  final Duration elapsed;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final bloc = context.read<CDLTestsBloc>();
    final review = state.view == QuizView.review;
    final score = state.score;
    final index = state.mistakeIndex;
    final last = index == score.mistakes.length - 1;
    final errors = score.mistakes.isNotEmpty;
    void restart() =>
        ExitConfirmationDialog.showAndHandle(context, resetQuizOnly: true);
    final actions = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        StudyPrimaryButton(
          title: context.tr(
            review
                ? (last
                    ? LocaleKeys.quizBackResult
                    : LocaleKeys.quizNextMistake)
                : errors
                ? LocaleKeys.quizReview
                : LocaleKeys.quizToList,
          ),
          trailing:
              review
                  ? const StudyIcon(
                    AppLogos.arrowRight,
                    StudyTheme.buttonText,
                    size: 22,
                  )
                  : null,
          onTap:
              review
                  ? () => bloc.add(ReviewMistakeEvent(last ? null : index + 1))
                  : errors
                  ? () => bloc.add(const ReviewMistakeEvent(0))
                  : onClose,
        ),
        const SizedBox(height: 10),
        StudyOutlineButton(
          title: context.tr(
            review ? LocaleKeys.quizPracticeMistakes : LocaleKeys.quizRepeat,
          ),
          onTap: review ? () => bloc.add(WorkOnMistakesEvent()) : restart,
        ),
      ],
    );
    return CustomScrollView(
      key: ValueKey((state.view, index)),
      primary: false,
      slivers: [
        SliverToBoxAdapter(
          child: CatalogHeader(
            title: context.tr(
              review ? LocaleKeys.quizReview : LocaleKeys.quizResult,
            ),
            onBack: onBack,
            trailing: StudyAction(
              label: context.tr(LocaleKeys.quizToList),
              onTap: onClose,
              decoration: colors.panel(radius: 15),
              child: Center(child: StudyIcon(AppLogos.close, colors.muted)),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  subtitle,
                  style: TextStyle(
                    inherit: false,
                    fontSize: 14,
                    color: colors.muted,
                  ),
                ),
                const SizedBox(height: 14),
                if (review)
                  MistakeReview(state: state, score: score)
                else
                  _Result(score: score, elapsed: elapsed),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          sliver: SliverFillRemaining(
            hasScrollBody: false,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Align(alignment: Alignment.bottomCenter, child: actions),
            ),
          ),
        ),
      ],
    );
  }
}

class _Result extends StatelessWidget {
  const _Result({required this.score, required this.elapsed});
  final QuizScore score;
  final Duration elapsed;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final tone = score.passed ? colors.success : colors.error;
    final muted = TextStyle(inherit: false, color: colors.muted, fontSize: 14);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
          decoration: colors.panel(gradient: colors.hero, radius: 22),
          child: Column(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: tone.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(24),
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: 7,
                  horizontal: 18,
                ),
                child: Text(
                  context
                      .tr(
                        score.passed
                            ? LocaleKeys.quizPassed
                            : LocaleKeys.quizFailed,
                      )
                      .toUpperCase(),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    inherit: false,
                    color: tone,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    letterSpacing: .6,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              StudyRing(
                fraction: score.percentage / 100,
                tone: tone,
                caption: context.tr(LocaleKeys.quizAccuracy),
              ),
              const SizedBox(height: 16),
              Text(
                context.tr(
                  LocaleKeys.quizThreshold,
                  args: ['${QuizScore.passingPercent}'],
                ),
                style: muted,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, box) {
            final stacked =
                box.maxWidth < MediaQuery.textScalerOf(context).scale(284);
            final width = stacked ? box.maxWidth : (box.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                for (final item in [
                  (
                    LocaleKeys.answerCorrect,
                    '${score.correct} / ${score.total}',
                    colors.success,
                  ),
                  (LocaleKeys.quizMistakes, '${score.wrong}', colors.error),
                ])
                  Container(
                    width: width,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: item.$3.withValues(alpha: .13),
                      borderRadius: BorderRadius.circular(17),
                      border: Border.all(color: item.$3.withValues(alpha: .33)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          context.tr(item.$1),
                          style: muted.copyWith(
                            color: item.$3,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            item.$2,
                            style: muted.copyWith(
                              color: item.$3,
                              fontSize: 26,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        Container(
          decoration: colors.panel(),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  StudyIcon(AppLogos.timer, colors.accent, size: 22),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      context.tr(LocaleKeys.quizDuration),
                      style: muted,
                    ),
                  ),
                ],
              ),
              Text(
                DateFormatters.formatDuration(elapsed),
                style: muted.copyWith(
                  color: colors.text,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
