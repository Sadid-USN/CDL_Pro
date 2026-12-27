import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/chapter_progress_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../category_labels.dart';
import 'catalog_header.dart';
import 'chapter_summary.dart';
import 'quiz_block_card.dart';

class ChapterList extends StatelessWidget {
  const ChapterList({
    super.key,
    required this.title,
    required this.category,
    required this.blocks,
    required this.premium,
    required this.checking,
    required this.onBack,
    required this.onOpen,
  });
  final String title, category;
  final List<QuizBlock> blocks;
  final bool premium, checking;
  final VoidCallback onBack;
  final ValueChanged<int> onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final progress = context.watch<ChapterProgressCubit>().state;
    final target = progress.destination(blocks, premium);
    final selected = target == null ? null : progress.byBlock[blocks[target]];
    final english = englishCategoryTitle(category);
    final muted = TextStyle(
      inherit: false,
      color: colors.muted,
      fontSize: 14,
      height: 1.25,
    );
    final button =
        target == null || selected == null
            ? null
            : Padding(
              padding: const EdgeInsets.symmetric(vertical: 10),
              child: StudyPrimaryButton(
                title: context.tr(
                  selected.remaining == 0
                      ? LocaleKeys.reviewBlock
                      : progress.answered == 0
                      ? LocaleKeys.start
                      : LocaleKeys.chapterContinue,
                ),
                trailing: const StudyIcon(
                  AppLogos.arrowRight,
                  StudyTheme.buttonText,
                ),
                onTap: () => onOpen(target),
              ),
            );
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: Column(
            children: [
              CatalogHeader(title: title, onBack: onBack),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final pinned =
                          box.maxHeight >
                          210 * MediaQuery.textScalerOf(context).scale(16) / 16;
                      return Column(
                        children: [
                          Expanded(
                            child: ListView(
                              key: PageStorageKey('blocks-$category'),
                              primary: false,
                              padding: const EdgeInsets.only(top: 2, bottom: 8),
                              children: [
                                Text(
                                  [
                                    if (english != title) english,
                                    context.tr(
                                      LocaleKeys.chapterQuestions,
                                      args: ['${blocks.last.questions.length}'],
                                    ),
                                  ].join(' · '),
                                  style: muted,
                                ),
                                const SizedBox(height: 12),
                                ChapterSummary(
                                  progress: progress,
                                  total: blocks.last.questions.length,
                                ),
                                const SizedBox(height: 16),
                                Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  spacing: 8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      context.tr(LocaleKeys.questionBlocks),
                                      style: TextStyle(
                                        inherit: false,
                                        color: colors.text,
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    if (checking)
                                      const CdlProLoader.compact(size: 18)
                                    else
                                      Text(
                                        context.tr(
                                          LocaleKeys.chapterCount,
                                          args: ['${blocks.length - 1}'],
                                        ),
                                        style: muted,
                                      ),
                                  ],
                                ),
                                for (final (index, block) in blocks.indexed)
                                  Padding(
                                    padding: EdgeInsets.only(
                                      top: block.number == null ? 18 : 9,
                                    ),
                                    child: QuizBlockCard(
                                      block: block,
                                      progress: progress.byBlock[block],
                                      locked: block.requiresPremium && !premium,
                                      onTap:
                                          block.requiresPremium && checking
                                              ? null
                                              : () => onOpen(index),
                                    ),
                                  ),
                                if (!pinned && button != null) button,
                              ],
                            ),
                          ),
                          if (pinned && button != null) button,
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
