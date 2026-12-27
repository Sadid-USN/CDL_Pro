import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_card.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/question_list_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

class QuizBlockCard extends StatelessWidget {
  const QuizBlockCard({
    super.key,
    required this.block,
    required this.progress,
    required this.locked,
    required this.onTap,
  });
  final QuizBlock block;
  final QuestionsReady? progress;
  final bool locked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final number = block.number;
    final value = progress;
    final status = switch (value) {
      null => null,
      QuestionsReady(remaining: 0) => LocaleKeys.chapterDone,
      QuestionsReady(:final answered) when answered.isEmpty =>
        LocaleKeys.chapterNew,
      _ => LocaleKeys.chapterActive,
    };
    final details = [
      if (value != null) '${value.answered.length}/${value.total}',
      if (value != null)
        context.tr(LocaleKeys.questionsLeft, args: ['${value.remaining}']),
      if (locked)
        context.tr(LocaleKeys.blockLocked)
      else if (!block.requiresPremium)
        context.tr(LocaleKeys.freeBlock),
    ];
    return Semantics(
      label: status == null ? null : context.tr(status),
      child: StudyCard(
        compact: true,
        title:
            number == null
                ? context.tr(LocaleKeys.allQuestions)
                : context.tr(
                  LocaleKeys.questionBlock,
                  args: [number.toString().padLeft(2, '0')],
                ),
        titleDetail: number == null ? null : '· ${block.range}',
        metric:
            value == null
                ? null
                : Text(
                  '${value.percent}%',
                  style: TextStyle(
                    inherit: false,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color:
                        value.remaining == 0
                            ? colors.success
                            : value.answered.isEmpty
                            ? colors.muted
                            : colors.accent,
                  ),
                ),
        subtitle: details.isEmpty ? null : details.join(' · '),
        locked: locked,
        onTap: onTap,
        footer:
            value == null
                ? null
                : TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: value.fraction),
                  duration:
                      MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  builder:
                      (_, fraction, _) => ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: ColoredBox(
                          color: colors.outline,
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: fraction,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color:
                                    value.remaining == 0
                                        ? colors.success
                                        : null,
                                gradient:
                                    value.remaining == 0
                                        ? null
                                        : StudyTheme.action,
                              ),
                              child: const SizedBox(height: 7),
                            ),
                          ),
                        ),
                      ),
                ),
      ),
    );
  }
}
