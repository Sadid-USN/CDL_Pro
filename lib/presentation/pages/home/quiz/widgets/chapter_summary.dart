import 'study_ring.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/chapter_progress_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ChapterSummary extends StatelessWidget {
  const ChapterSummary({
    super.key,
    required this.progress,
    required this.total,
  });
  final ChapterProgress progress;
  final int total;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final muted = TextStyle(inherit: false, color: colors.muted, fontSize: 15);
    final fraction = total == 0 ? 0.0 : progress.answered / total;
    return DecoratedBox(
      decoration: colors.panel(gradient: colors.hero, radius: 22),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: switch (progress.phase) {
          ChapterLoad.loading => const Center(child: CdlProLoader(size: 64)),
          ChapterLoad.failed => Column(
            children: [
              Text(context.tr(LocaleKeys.progressUnavailable), style: muted),
              const SizedBox(height: 8),
              StudyPrimaryButton(
                title: context.tr(LocaleKeys.catalogRetry),
                onTap: context.read<ChapterProgressCubit>().refresh,
              ),
            ],
          ),
          ChapterLoad.ready => LayoutBuilder(
            builder: (context, box) {
              final details = Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(context.tr(LocaleKeys.chapterProgress), style: muted),
                  const SizedBox(height: 6),
                  Text(
                    '${progress.answered} / $total',
                    style: TextStyle(
                      inherit: false,
                      color: colors.text,
                      fontSize: 31,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    context.tr(
                      LocaleKeys.questionsLeft,
                      args: ['${total - progress.answered}'],
                    ),
                    style: muted,
                  ),
                ],
              );
              final ring = StudyRing(fraction: fraction);
              if (box.maxWidth <
                  100 + MediaQuery.textScalerOf(context).scale(146)) {
                return Wrap(
                  spacing: 14,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceBetween,
                  children: [details, ring],
                );
              }
              return Row(children: [Expanded(child: details), ring]);
            },
          ),
        },
      ),
    );
  }
}
