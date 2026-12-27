import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/domain/models/quiz_score.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'gallery_button.dart';

class MistakeReview extends StatelessWidget {
  const MistakeReview({super.key, required this.state, required this.score});
  final QuizLoadedState state;
  final QuizScore score;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final q = score.mistakes[state.mistakeIndex];
    final number = state.allQuestions.indexWhere((item) => item.id == q.id) + 1;
    final selected = state.userAnswers[q.question]!;
    final base = TextStyle(
      inherit: false,
      color: colors.text,
      fontSize: 16,
      height: 1.35,
    );
    String option(String key) =>
        q.options[key] == null ? key : '$key · ${q.options[key]}';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(
              context.tr(
                LocaleKeys.question,
                namedArgs: {'questionNumber': '$number'},
              ),
              style: base.copyWith(
                color: colors.muted,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(
              '${context.tr(LocaleKeys.quizMistakes)} · ${state.mistakeIndex + 1}/${score.mistakes.length}',
              style: base.copyWith(
                color: colors.error,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          q.question,
          style: base.copyWith(fontSize: 21, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 18),
        for (final item in [
          (LocaleKeys.quizMyAnswer, selected, colors.error, AppLogos.wrong),
          (
            LocaleKeys.quizRightAnswer,
            q.correctOption,
            colors.success,
            AppLogos.correct,
          ),
        ])
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: item.$3.withValues(alpha: .12),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: item.$3.withValues(alpha: .45)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                StudyIcon(item.$4, item.$3, size: 23),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.tr(item.$1),
                        style: base.copyWith(
                          color: item.$3,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        option(item.$2),
                        style: base.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        if (q.description.trim().isNotEmpty || (q.images?.isNotEmpty ?? false))
          Container(
            padding: const EdgeInsets.all(16),
            decoration: colors.panel(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(LocaleKeys.explanation),
                  style: base.copyWith(fontWeight: FontWeight.w800),
                ),
                if (q.description.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(
                    q.description,
                    style: base.copyWith(color: colors.muted),
                  ),
                ],
                if (q.images?.isNotEmpty ?? false)
                  GalleryButton(images: q.images),
              ],
            ),
          ),
      ],
    );
  }
}
