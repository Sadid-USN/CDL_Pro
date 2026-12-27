import 'quiz_listen_button.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'gallery_button.dart';

enum _OptionStatus { idle, selected, correct, incorrect }

class QuizOptions extends HookWidget {
  const QuizOptions({
    super.key,
    required this.question,
    required this.confirmed,
    required this.pending,
    required this.onSelect,
  });
  final Question question;
  final String? confirmed, pending;
  final ValueChanged<String> onSelect;
  @override
  Widget build(BuildContext context) {
    final feedbackKey = useMemoized(() => GlobalKey());
    final wasPending = usePrevious(pending);
    final reduced = MediaQuery.disableAnimationsOf(context);
    useEffect(() {
      if (confirmed != null && wasPending != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          final feedback = feedbackKey.currentContext;
          if (feedback == null) return;
          Scrollable.ensureVisible(
            feedback,
            alignment: .35,
            duration:
                reduced ? Duration.zero : const Duration(milliseconds: 240),
            curve: Curves.easeOut,
          );
        });
      }
      return null;
    }, [confirmed]);
    final options = question.options.keys.toList()..sort();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final key in options)
          Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: _OptionCard(
              letter: key,
              text: question.options[key]!,
              selected: (confirmed ?? pending) == key,
              status:
                  confirmed == null
                      ? key == pending
                          ? _OptionStatus.selected
                          : _OptionStatus.idle
                      : key == question.correctOption
                      ? _OptionStatus.correct
                      : key == confirmed
                      ? _OptionStatus.incorrect
                      : _OptionStatus.idle,
              onTap: confirmed != null ? null : () => onSelect(key),
            ),
          ),
        if (confirmed != null)
          _Explanation(
            key: feedbackKey,
            question: question,
            correct: confirmed == question.correctOption,
          ),
      ],
    );
  }
}

class _OptionCard extends StatelessWidget {
  const _OptionCard({
    required this.letter,
    required this.text,
    required this.status,
    required this.onTap,
    required this.selected,
  });
  final String letter, text;
  final bool selected;
  final _OptionStatus status;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final tone = switch (status) {
      _OptionStatus.idle => null,
      _OptionStatus.selected => colors.selection,
      _OptionStatus.correct => colors.success,
      _OptionStatus.incorrect => colors.error,
    };
    final result = switch (status) {
      _OptionStatus.correct => (AppLogos.check, LocaleKeys.answerCorrect),
      _OptionStatus.incorrect => (AppLogos.close, LocaleKeys.answerIncorrect),
      _ => null,
    };
    return StudyAction(
      label: result == null ? null : context.tr(result.$2),
      onTap: onTap,
      selected: selected,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color:
            tone == null
                ? colors.surface
                : Color.alphaBlend(
                  tone.withValues(
                    alpha: status == _OptionStatus.selected ? 0.22 : 0.14,
                  ),
                  colors.surface,
                ),
        border: Border.all(color: tone ?? colors.outline, width: 1.25),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(11, 5, 4, 5),
        child: Row(
          children: [
            Container(
              constraints: const BoxConstraints(minWidth: 29, minHeight: 29),
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: tone ?? colors.outline,
              ),
              child: Center(
                child: Text(
                  letter,
                  style: TextStyle(
                    inherit: false,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color:
                        status == _OptionStatus.selected
                            ? StudyTheme.buttonText
                            : tone == null
                            ? colors.text
                            : colors.background,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  inherit: false,
                  color: colors.text,
                  fontSize: 16,
                  height: 1.28,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (result != null) ...[
              const SizedBox(width: 6),
              StudyIcon(result.$1, tone!, size: 21),
            ],
            QuizListenButton(text: text, letter: letter),
          ],
        ),
      ),
    );
  }
}

class _Explanation extends StatelessWidget {
  const _Explanation({
    super.key,
    required this.question,
    required this.correct,
  });
  final Question question;
  final bool correct;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final tone = correct ? colors.success : colors.error;
    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(top: 4, bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: tone.withValues(alpha: .12),
          border: Border.all(color: tone.withValues(alpha: .4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                StudyIcon(
                  correct ? AppLogos.correct : AppLogos.wrong,
                  tone,
                  size: 23,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    context.tr(
                      correct
                          ? LocaleKeys.answerCorrect
                          : LocaleKeys.answerIncorrect,
                    ),
                    style: TextStyle(
                      inherit: false,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: tone,
                    ),
                  ),
                ),
              ],
            ),
            if (question.description.trim().isNotEmpty) ...[
              const SizedBox(height: 7),
              Text(
                question.description,
                style: TextStyle(
                  inherit: false,
                  color: colors.text,
                  fontSize: 15,
                  height: 1.4,
                ),
              ),
            ],
            if (question.images?.isNotEmpty ?? false)
              GalleryButton(images: question.images),
          ],
        ),
      ),
    );
  }
}
