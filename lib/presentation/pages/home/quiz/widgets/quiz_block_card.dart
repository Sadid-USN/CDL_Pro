import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_card.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class QuizBlockCard extends StatelessWidget {
  const QuizBlockCard({
    super.key,
    required this.block,
    required this.category,
    required this.locked,
    required this.onTap,
  });
  final QuizBlock block;
  final String category;
  final bool locked;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final language = context.locale.languageCode;
    final answered = context.select((CDLTestsBloc bloc) {
      final score = bloc.cachedScore(block.questions, category, language);
      return score?.answered;
    });
    final total = block.questions.length;
    final number = block.number;
    final title =
        number == null
            ? context.tr(LocaleKeys.allQuestions)
            : context.tr(
              LocaleKeys.questionBlock,
              args: [number.toString().padLeft(2, '0')],
            );
    final details = [
      block.range,
      if (locked) context.tr(LocaleKeys.blockLocked),
      if (answered != null)
        context.tr(LocaleKeys.questionsLeft, args: ['${total - answered}']),
    ];
    return StudyCard(
      title: title,
      subtitle: details.join(' · '),
      locked: locked,
      onTap: onTap,
      footer:
          answered == null
              ? null
              : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$answered / $total  ·  ${(100 * answered / total).round()}%',
                    style: TextStyle(
                      inherit: false,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: colors.accent,
                    ),
                  ),
                  const SizedBox(height: 6),
                  LinearProgressIndicator(
                    value: answered / total,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(6),
                    color: colors.accent,
                    backgroundColor: colors.outline,
                  ),
                ],
              ),
    );
  }
}
