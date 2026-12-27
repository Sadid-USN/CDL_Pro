import 'package:cdl_pro/presentation/blocs/inspection_speech_cubit.dart';
import 'dart:math' as math;
import 'inspection_listen_button.dart';
import 'package:cdl_pro/core/utils/study_disclosure.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/domain/models/pre_trip_inspection_model.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/inspection_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

extension InspectionIcon on PreTripChapter {
  String get inspectionIcon => switch (chapterId) {
    1 => AppLogos.airBrakes,
    2 => AppLogos.truck,
    _ => AppLogos.preTripInspection,
  };
}

class InspectionMaterial extends HookWidget {
  const InspectionMaterial({
    super.key,
    required this.chapter,
    required this.chapters,
  });
  final PreTripChapter chapter;
  final List<PreTripChapter> chapters;
  static const _pageSize = 4;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final lang = context.locale.languageCode;
    final speech = useInspectionSpeech(context, chapter);
    final pages = (chapter.steps.length / _pageSize).ceil();
    final controller = usePageController(keepPage: false);
    final current = useState(0);
    final expanded = useState(<int>{});
    final page = math.min(current.value, pages - 1);
    final reduced = MediaQuery.disableAnimationsOf(context);
    void move(int to) {
      speech.stop();
      if (reduced) {
        controller.jumpToPage(to);
        return;
      }
      controller.animateToPage(
        to,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }

    final next = chapters.elementAtOrNull(chapters.indexOf(chapter) + 1);
    return Column(
      children: [
        Expanded(
          child: PageView.builder(
            controller: controller,
            itemCount: pages,
            onPageChanged: (index) {
              speech.stop();
              current.value = index;
            },
            itemBuilder: (context, index) {
              final first = index * _pageSize;
              final steps = chapter.steps.skip(first).take(_pageSize).toList();
              return SingleChildScrollView(
                primary: false,
                key: PageStorageKey(('inspection', chapter.chapterId, index)),
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _ChapterBanner(chapter: chapter),
                    for (final (i, step) in steps.indexed)
                      Padding(
                        padding: const EdgeInsets.only(top: 10),
                        child: StudyDisclosure(
                          key: ValueKey('inspection-step-${first + i + 1}'),
                          title: context.tr(
                            LocaleKeys.inspectionStep,
                            args: ['${first + i + 1}'],
                          ),
                          preview: step.textFor(lang).replaceAll('\n', ' · '),
                          expanded: expanded.value.contains(first + i),
                          onToggle: () {
                            final updated = {...expanded.value};
                            if (updated.remove(first + i)) {
                              if (speech.statusFor(step.en, 'en') ==
                                      SpeechStatus.reading ||
                                  speech.statusFor(step.textFor(lang), lang) ==
                                      SpeechStatus.reading) {
                                speech.stop();
                              }
                            } else {
                              updated.add(first + i);
                            }
                            expanded.value = updated;
                          },
                          child: _StepContent(
                            step: step,
                            chapterId: chapter.chapterId,
                          ),
                        ),
                      ),

                    const SizedBox(height: 14),
                    StudyPrimaryButton(
                      title: context.tr(
                        next == null
                            ? LocaleKeys.inspectionSections
                            : LocaleKeys.inspectionNext,
                      ),
                      trailing: const StudyIcon(
                        AppLogos.arrowRight,
                        StudyTheme.buttonText,
                      ),
                      onTap:
                          () => context.read<InspectionCubit>().select(
                            next?.chapterId,
                          ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        if (pages > 1)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                for (final forward in [false, true]) ...[
                  if (forward)
                    Expanded(
                      child: Center(
                        child: Text(
                          '${page + 1} / $pages',
                          style: TextStyle(
                            inherit: false,
                            color: colors.text,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  StudyAction(
                    label: context.tr(
                      forward ? LocaleKeys.next : LocaleKeys.previous,
                    ),
                    onTap:
                        (forward ? page == pages - 1 : page == 0)
                            ? null
                            : () => move(page + (forward ? 1 : -1)),
                    decoration: colors.panel(radius: 14),
                    child: Center(
                      child: StudyIcon(
                        forward ? AppLogos.arrowRight : AppLogos.back,
                        (forward ? page == pages - 1 : page == 0)
                            ? colors.outline
                            : colors.accent,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _ChapterBanner extends StatelessWidget {
  const _ChapterBanner({required this.chapter});
  final PreTripChapter chapter;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final lang = context.locale.languageCode;
    final text = TextStyle(
      inherit: false,
      fontSize: 16,
      height: 1.25,
      fontWeight: FontWeight.w800,
      color: colors.text,
    );
    final muted = text.copyWith(
      fontSize: 14,
      height: 1.4,
      fontWeight: FontWeight.w400,
      color: colors.muted,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          decoration: colors.panel(radius: 22, gradient: colors.hero),
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Container(
                decoration: colors.panel(radius: 50, highlighted: true),
                padding: const EdgeInsets.all(13),
                child: StudyIcon(
                  chapter.inspectionIcon,
                  colors.accent,
                  size: 62,
                ),
              ),
              const SizedBox(height: 9),
              Text(
                chapter.titleFor(lang),
                textAlign: TextAlign.center,
                style: text,
              ),
              if (lang != 'en')
                Text(
                  chapter.titleFor('en'),
                  textAlign: TextAlign.center,
                  style: muted,
                ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text(
          context.tr(LocaleKeys.inspectionMaterial),
          style: text.copyWith(fontSize: 22),
        ),
        const SizedBox(height: 5),
        Text(context.tr(LocaleKeys.inspectionHint), style: muted),
        const SizedBox(height: 6),
      ],
    );
  }
}

class _StepContent extends StatelessWidget {
  const _StepContent({required this.step, required this.chapterId});
  final int chapterId;
  final PreTripStep step;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final language = context.locale.languageCode;
    final text = step.textFor(language);
    final base = TextStyle(
      inherit: false,
      fontSize: 16,
      height: 1.45,
      color: colors.text,
    );
    final label = base.copyWith(
      fontSize: 13,
      color: colors.accent,
      fontWeight: FontWeight.w700,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            InspectionListenButton(
              step: step,
              language: 'en',
              chapterId: chapterId,
            ),
            const InspectionSpeedButton(),
            if (text != step.en)
              InspectionListenButton(
                step: step,
                language: language,
                chapterId: chapterId,
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(text, style: base),
        if (text != step.en) ...[
          const SizedBox(height: 12),
          Text(context.tr(LocaleKeys.inspectionEnglish), style: label),
          Text(step.en, style: base.copyWith(fontWeight: FontWeight.w600)),
        ],
        if (step.pronunciation.trim().isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(context.tr(LocaleKeys.inspectionPronunciation), style: label),
          Text(
            step.pronunciation,
            style: base.copyWith(
              color: colors.muted,
              fontSize: 15,
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ],
    );
  }
}
