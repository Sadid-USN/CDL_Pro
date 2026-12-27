import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/question_list_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

class QuestionSummary extends StatelessWidget {
  const QuestionSummary({
    super.key,
    required this.block,
    required this.title,
    required this.progress,
  });
  final QuizBlock block;
  final String title;
  final QuestionsReady progress;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final muted = TextStyle(inherit: false, color: colors.muted, fontSize: 14);
    final heading = TextStyle(
      inherit: false,
      color: colors.text,
      fontSize: 18,
      fontWeight: FontWeight.w800,
    );
    return SliverToBoxAdapter(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('$title · ${block.range}', style: muted),
          const SizedBox(height: 12),
          DecoratedBox(
            decoration: colors.panel(gradient: colors.hero, radius: 22),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 6,
                    children: [
                      Text(
                        context.tr(
                          LocaleKeys.blockAnswered,
                          args: [
                            '${progress.answered.length}',
                            '${progress.total}',
                          ],
                        ),
                        style: heading,
                      ),
                      Text(
                        '${progress.percent}%',
                        style: heading.copyWith(color: colors.accent),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progress.fraction),
                    duration:
                        MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : const Duration(milliseconds: 320),
                    curve: Curves.easeOutCubic,
                    builder: (_, value, _) => _Timeline(fraction: value),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Text(
                        context.tr(
                          LocaleKeys.questionsLeft,
                          args: ['${progress.remaining}'],
                        ),
                        style: muted,
                      ),
                      if (!block.requiresPremium)
                        Text(
                          context.tr(LocaleKeys.freeBlock),
                          style: muted.copyWith(
                            color: colors.success,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(context.tr(LocaleKeys.chooseQuestion), style: heading),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.fraction});
  final double fraction;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    const count = 24;
    return Row(
      children: [
        for (int i = 0; i < count; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: ColoredBox(
                  color: colors.outline,
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: (fraction * count - i).clamp(0.0, 1.0),
                    child: const DecoratedBox(
                      decoration: BoxDecoration(gradient: StudyTheme.action),
                      child: SizedBox(height: 8),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
