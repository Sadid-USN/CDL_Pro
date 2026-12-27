import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/date_formatters.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'study_timeline.dart';

class ProgressBar extends StatelessWidget {
  const ProgressBar({super.key, required this.state});
  final QuizLoadedState state;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final score = state.score;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: colors.panel(gradient: colors.hero, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              Text(
                context.tr(
                  LocaleKeys.quizPosition,
                  args: ['${state.currentPage + 1}', '${score.total}'],
                ),
                style: TextStyle(
                  inherit: false,
                  color: colors.text,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const _ElapsedTime(),
            ],
          ),
          const SizedBox(height: 10),
          StudyTimeline(
            fraction: score.total == 0 ? 0 : score.answered / score.total,
          ),
          const SizedBox(height: 10),
          Text(
            [
              context.tr(LocaleKeys.quizAnswered, args: ['${score.answered}']),
              context.tr(
                LocaleKeys.questionsLeft,
                args: ['${score.total - score.answered}'],
              ),
            ].join(' · '),
            style: TextStyle(inherit: false, color: colors.muted, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

class _ElapsedTime extends StatelessWidget {
  const _ElapsedTime();
  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CDLTestsBloc>();
    final colors = StudyTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: colors.panel(highlighted: true, radius: 11),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          StudyIcon(AppLogos.timer, colors.accent, size: 19),
          const SizedBox(width: 6),
          Flexible(
            child: StreamBuilder<Duration>(
              stream: bloc.timerStream,
              initialData: bloc.elapsed,
              builder:
                  (_, snapshot) => Text(
                    DateFormatters.formatDuration(
                      snapshot.data ?? Duration.zero,
                    ),
                    style: TextStyle(
                      inherit: false,
                      fontFeatures: const [FontFeature.tabularFigures()],
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: colors.text,
                    ),
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
