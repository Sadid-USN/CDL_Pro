import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/question_list_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'question_summary.dart';

enum _Status {
  correct(LocaleKeys.answerCorrect, AppLogos.check),
  incorrect(LocaleKeys.answerIncorrect, AppLogos.close),
  unopened(LocaleKeys.questionUnopened),
  remaining(LocaleKeys.unansweredLabel);

  const _Status(this.label, [this.icon]);
  final String? icon;
  Color color(StudyTheme colors) => switch (this) {
    correct => colors.success,
    incorrect => colors.error,
    unopened => colors.accent,
    remaining => colors.muted,
  };
  final String label;
}

class QuestionGrid extends StatelessWidget {
  const QuestionGrid({
    super.key,
    required this.block,
    required this.title,
    required this.progress,
    required this.onOpen,
  });
  final QuizBlock block;
  final String title;
  final QuestionsReady progress;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final next = progress.nextIndex;
    final footer = Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const _QuestionLegend(),
          const SizedBox(height: 12),
          StudyPrimaryButton(
            title:
                next == null
                    ? context.tr(LocaleKeys.reviewBlock)
                    : context.tr(
                      LocaleKeys.resumeQuestion,
                      args: ['${block.start + next}'],
                    ),
            trailing: const StudyIcon(
              AppLogos.arrowRight,
              StudyTheme.buttonText,
            ),
            onTap: () => onOpen(next ?? 0),
          ),
        ],
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, box) {
          final scale = (MediaQuery.textScalerOf(context).scale(16) / 16).clamp(
            1.0,
            double.infinity,
          );
          final columns = ((box.maxWidth + 8) / (56 * scale)).floor().clamp(
            1,
            5,
          );
          final pin =
              box.maxHeight > 265 * scale && box.maxWidth >= 260 * scale;
          return Column(
            children: [
              Expanded(
                child: CustomScrollView(
                  key: PageStorageKey((title, block.number, block.start)),
                  primary: false,
                  slivers: [
                    QuestionSummary(
                      block: block,
                      title: title,
                      progress: progress,
                    ),
                    SliverGrid.builder(
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisExtent: 48 * scale,
                        crossAxisSpacing: 6,
                      ),
                      itemCount: block.questions.length,
                      itemBuilder: (context, i) {
                        final q = block.questions[i];
                        final status = switch (progress.correctById[q.id]) {
                          true => _Status.correct,
                          false => _Status.incorrect,
                          null =>
                            progress.opened.contains(q.id)
                                ? _Status.remaining
                                : _Status.unopened,
                        };
                        return _QuestionCell(
                          key: ValueKey(q.id),
                          number: block.start + i,
                          status: status,
                          onTap: () => onOpen(i),
                        );
                      },
                    ),
                    if (!pin) SliverToBoxAdapter(child: footer),
                  ],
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

class _QuestionLegend extends StatelessWidget {
  const _QuestionLegend();
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 9,
      runSpacing: 5,
      children: [
        for (final status in _Status.values)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (status.icon case final icon?)
                StudyIcon(icon, status.color(colors), size: 16)
              else
                _QuestionDot(status: status),
              const SizedBox(width: 3),
              Flexible(
                child: Text(
                  context.tr(status.label),
                  style: TextStyle(
                    inherit: false,
                    color: colors.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _QuestionDot extends StatelessWidget {
  const _QuestionDot({required this.status});
  final _Status status;
  @override
  Widget build(BuildContext context) {
    final color = status.color(StudyTheme.of(context));
    return Container(
      width: 7,
      height: 7,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: status == _Status.unopened ? color : null,
        border: Border.all(color: color),
      ),
    );
  }
}

class _QuestionCell extends HookWidget {
  const _QuestionCell({
    super.key,
    required this.number,
    required this.status,
    required this.onTap,
  });
  final int number;
  final _Status status;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final tinted = status != _Status.remaining;
    final tone = status.color(colors);
    final pressed = useState(false);
    final motion = !MediaQuery.disableAnimationsOf(context);
    return StudyAction(
      label: context.tr(status.label),
      onTap: onTap,
      showInk: false,
      onHighlightChanged: motion ? (value) => pressed.value = value : null,
      child: AnimatedScale(
        scale: motion && pressed.value ? .96 : 1,
        duration: motion ? const Duration(milliseconds: 110) : Duration.zero,
        curve: Curves.easeOut,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 3),
          decoration: BoxDecoration(
            color:
                tinted
                    ? Color.alphaBlend(
                      tone.withValues(alpha: .13),
                      colors.surface,
                    )
                    : Color.lerp(colors.surface, colors.outline, .26),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: tinted ? tone.withValues(alpha: .32) : colors.outline,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 5),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    '$number',
                    style: TextStyle(
                      inherit: false,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: tone,
                    ),
                  ),
                ),
              ),
              if (status == _Status.unopened)
                Positioned(
                  top: 5,
                  right: 5,
                  child: _QuestionDot(status: status),
                )
              else if (status.icon case final icon?)
                Positioned(
                  top: 1,
                  right: 1,
                  child: StudyIcon(icon, tone, size: 14),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
