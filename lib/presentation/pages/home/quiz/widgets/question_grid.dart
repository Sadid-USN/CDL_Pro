import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/question_list_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

import 'question_summary.dart';

enum _Status {
  answered(LocaleKeys.answeredLabel, "●"),
  next(LocaleKeys.upNext, "◇"),
  remaining(LocaleKeys.unansweredLabel, "○");

  const _Status(this.label, this.marker);
  final String label, marker;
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
    final colors = StudyTheme.of(context);
    final next = progress.nextIndex;
    final muted = TextStyle(inherit: false, color: colors.muted, fontSize: 14);
    final button = StudyPrimaryButton(
      title:
          next == null
              ? context.tr(LocaleKeys.reviewBlock)
              : context.tr(
                LocaleKeys.resumeQuestion,
                args: ['${block.start + next}'],
              ),
      trailing: const StudyIcon(AppLogos.arrowRight, StudyTheme.buttonText),
      onTap: () => onOpen(next ?? 0),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: LayoutBuilder(
        builder: (context, box) {
          final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
          final columns = ((box.maxWidth + 8) / (56 * scale)).floor().clamp(
            1,
            5,
          );
          final pin = box.maxHeight > 210 * scale;
          return Column(
            children: [
              Expanded(
                child: CustomScrollView(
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
                        mainAxisExtent: 48 * scale.clamp(1.0, double.infinity),
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 7,
                      ),
                      itemCount: block.questions.length,
                      itemBuilder: (context, i) {
                        final q = block.questions[i];
                        final status =
                            progress.answered.contains(q.id)
                                ? _Status.answered
                                : i == next
                                ? _Status.next
                                : _Status.remaining;
                        return _QuestionCell(
                          key: ValueKey(q.id),
                          number: block.start + i,
                          status: status,
                          onTap: () => onOpen(i),
                        );
                      },
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        child: Column(
                          children: [
                            Wrap(
                              spacing: 14,
                              runSpacing: 6,
                              children: [
                                for (final status in _Status.values)
                                  Text(
                                    '${status.marker} ${context.tr(status.label)}',
                                    style: muted.copyWith(fontSize: 12),
                                  ),
                              ],
                            ),
                            if (!pin) ...[const SizedBox(height: 12), button],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (pin)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: button,
                ),
            ],
          );
        },
      ),
    );
  }
}

class _QuestionCell extends StatelessWidget {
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
    final answered = status == _Status.answered;
    final next = status == _Status.next;
    return StudyAction(
      label: context.tr(status.label),
      onTap: onTap,
      decoration: BoxDecoration(
        color: answered ? colors.accent.withValues(alpha: .16) : colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: next ? colors.accent : colors.outline,
          width: next ? 2 : 1,
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Text(
            '$number',
            style: TextStyle(
              inherit: false,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: answered || next ? colors.accent : colors.text,
            ),
          ),
          if (answered)
            Positioned(
              top: 5,
              right: 5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: colors.accent,
                  shape: BoxShape.circle,
                ),
                child: const SizedBox.square(dimension: 5),
              ),
            ),
        ],
      ),
    );
  }
}
