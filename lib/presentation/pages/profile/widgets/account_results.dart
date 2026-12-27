import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:cdl_pro/core/extensions/chapters_extentions.dart';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:cdl_pro/presentation/blocs/account_navigation.dart';
import 'package:cdl_pro/presentation/blocs/chapter_progress_cubit.dart';
import 'package:cdl_pro/presentation/blocs/test_catalog_cubit.dart';
import 'package:get_it/get_it.dart';
import 'package:flutter/material.dart';
import '../../home/quiz/category_labels.dart';

class AccountResults extends StatelessWidget {
  const AccountResults({super.key, required this.uid, required this.section});
  final String uid;
  final AccountSection section;
  @override
  Widget build(BuildContext context) {
    final catalog = context.watch<TestCatalogCubit>().state;
    final colors = StudyTheme.of(context);
    final language = context.locale.languageCode;
    if (catalog is CatalogLoading) return const Center(child: CdlProLoader());
    final chapters =
        catalog is CatalogReady ? catalog.data.model?.chapters.toMap() : null;
    final history = section == AccountSection.attempts;
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        if (chapters == null ||
            chapters.values.every((c) => c.questions.isEmpty)) ...[
          Text(
            context.tr(
              catalog is CatalogFailed
                  ? LocaleKeys.catalogError
                  : LocaleKeys.catalogEmpty,
            ),
            style: TextStyle(color: colors.muted),
          ),
          StudyOutlineButton(
            title: context.tr(LocaleKeys.catalogRetry),
            onTap: context.read<TestCatalogCubit>().retry,
          ),
        ] else ...[
          if (history)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(
                context.tr(LocaleKeys.accountLatest),
                style: TextStyle(color: colors.muted),
              ),
            ),
          for (final entry in chapters.entries)
            if (entry.value.questions.isNotEmpty)
              BlocProvider(
                key: ValueKey((uid, language, entry.key, entry.value)),
                create:
                    (_) => ChapterProgressCubit(
                      blocks: QuizBlock.forChapter(entry.value),
                      category: entry.key,
                      language: language,
                      uid: uid,
                      repository: GetIt.I<QuizProgressRepository>(),
                    ),
                child: _CategoryResult(
                  history: history,
                  total: entry.value.questions.length,
                  category: entry.key,
                ),
              ),
        ],
      ],
    );
  }
}

class _CategoryResult extends StatelessWidget {
  const _CategoryResult({
    required this.history,
    required this.total,
    required this.category,
  });
  final bool history;
  final int total;
  final String category;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final progress = context.watch<ChapterProgressCubit>().state;
    final (title, icon) = categoryLabels[category]!;
    final detail = TextStyle(inherit: false, color: colors.muted, fontSize: 14);
    final heading = TextStyle(
      inherit: false,
      color: colors.text,
      fontSize: 16,
      fontWeight: FontWeight.w700,
    );
    String count(int answered, int total) =>
        context.tr(LocaleKeys.blockAnswered, args: ['$answered', '$total']);
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: colors.panel(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StudyIcon(icon, colors.accent),
              const SizedBox(width: 10),
              Expanded(child: Text(context.tr(title), style: heading)),
            ],
          ),
          const SizedBox(height: 12),
          if (progress.phase == ChapterLoad.loading)
            const Center(child: CdlProLoader())
          else if (progress.phase == ChapterLoad.failed) ...[
            Text(context.tr(LocaleKeys.progressUnavailable), style: detail),
            StudyOutlineButton(
              title: context.tr(LocaleKeys.catalogRetry),
              onTap: context.read<ChapterProgressCubit>().refresh,
            ),
          ] else if (!history) ...[
            Text(count(progress.answered, total), style: detail),
            const SizedBox(height: 10),
            LinearProgressIndicator(
              value: progress.answered / total,
              minHeight: 7,
              borderRadius: BorderRadius.circular(6),
              backgroundColor: colors.outline,
              color:
                  progress.answered == total ? colors.success : colors.accent,
            ),
          ] else if (progress.answered == 0)
            Text(context.tr(LocaleKeys.chapterNew), style: detail)
          else
            for (final attempt in progress.attempts) ...[
              Divider(color: colors.outline),
              Text(
                attempt.number == null
                    ? context.tr(LocaleKeys.allQuestions)
                    : context.tr(
                      LocaleKeys.questionBlock,
                      args: ['${attempt.number}'],
                    ),
                style: heading,
              ),
              const SizedBox(height: 4),
              Text(count(attempt.answered, attempt.total), style: detail),
              const SizedBox(height: 6),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                children: [
                  Text(
                    '${context.tr(LocaleKeys.correctAnswers)} · ${attempt.correct}',
                    style: detail.copyWith(color: colors.success),
                  ),
                  Text(
                    '${context.tr(LocaleKeys.quizMistakes)} · ${attempt.answered - attempt.correct}',
                    style: detail.copyWith(color: colors.error),
                  ),
                ],
              ),
            ],
        ],
      ),
    );
  }
}
