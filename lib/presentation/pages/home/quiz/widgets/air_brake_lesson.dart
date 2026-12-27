import 'package:cdl_pro/core/utils/study_disclosure.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/domain/models/pre_trip_inspection_model.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/inspection_cubit.dart';
import 'inspection_listen_button.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

extension _SceneTitle on AirBrakeScene {
  String get title => switch (this) {
    AirBrakeScene.chocks => LocaleKeys.airChocks,
    AirBrakeScene.leak => LocaleKeys.airLeak,
    AirBrakeScene.warning => LocaleKeys.airWarning,
    AirBrakeScene.valves => LocaleKeys.airValves,
    AirBrakeScene.rebuild => LocaleKeys.airRebuild,
    AirBrakeScene.tractor => LocaleKeys.airTractor,
    AirBrakeScene.trailer => LocaleKeys.airTrailer,
    AirBrakeScene.service => LocaleKeys.airService,
  };
}

class AirBrakeLesson extends HookWidget {
  const AirBrakeLesson({super.key, required this.chapter, required this.next});
  final PreTripChapter chapter;
  final PreTripChapter? next;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final controller = usePageController(keepPage: false);
    final index = useState(0);
    final speech = useInspectionSpeech(context, chapter);
    final lang = context.locale.languageCode;
    final translation = useState(false);
    final reduce = MediaQuery.disableAnimationsOf(context);
    final count = chapter.steps.length;
    final last = index.value == count - 1;
    void move(int offset) {
      speech.stop();
      if (last && offset > 0) {
        context.read<InspectionCubit>().select(next?.chapterId);
        return;
      }
      final target = index.value + offset;
      if (reduce) {
        controller.jumpToPage(target);
      } else {
        controller.animateToPage(
          target,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
        );
      }
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
          child: Row(
            children: [
              for (int i = 0; i < count; i++)
                Expanded(
                  child: AnimatedContainer(
                    duration:
                        reduce
                            ? Duration.zero
                            : const Duration(milliseconds: 180),
                    height: 5,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      color: i <= index.value ? colors.accent : colors.outline,
                    ),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: PageView.builder(
            controller: controller,
            itemCount: count,
            onPageChanged: (i) {
              speech.stop();
              index.value = i;
            },
            itemBuilder:
                (context, i) => _IllustratedStep(
                  step: chapter.steps[i],
                  number: i + 1,
                  count: count,
                  language: translation.value ? lang : 'en',
                  onChangeLanguage: () {
                    speech.stop();
                    translation.value = !translation.value;
                  },
                ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
          child: Row(
            children: [
              StudyAction(
                label: context.tr(LocaleKeys.previous),
                decoration: colors.panel(radius: 16),
                onTap: index.value == 0 ? null : () => move(-1),
                child: Center(
                  child: StudyIcon(
                    AppLogos.back,
                    index.value == 0 ? colors.outline : colors.text,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StudyPrimaryButton(
                  title: context.tr(
                    last
                        ? (next == null
                            ? LocaleKeys.inspectionSections
                            : LocaleKeys.inspectionNext)
                        : LocaleKeys.next,
                  ),
                  onTap: () => move(1),
                  trailing: const StudyIcon(
                    AppLogos.arrowRight,
                    StudyTheme.buttonText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _IllustratedStep extends HookWidget {
  const _IllustratedStep({
    required this.step,
    required this.number,
    required this.count,
    required this.language,
    required this.onChangeLanguage,
  });
  final PreTripStep step;
  final int number, count;
  final String language;
  final VoidCallback onChangeLanguage;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final showPronunciation = useState(false);
    final scene = step.scene!;
    final title = context.tr(scene.title);
    final text = step.textFor(language);
    final locale = context.locale.languageCode;
    final base = TextStyle(
      inherit: false,
      color: colors.text,
      fontSize: 17,
      height: 1.45,
    );
    final small = base.copyWith(fontSize: 13, color: colors.muted);
    final label = small.copyWith(
      color: colors.accent,
      fontWeight: FontWeight.w800,
    );
    return SingleChildScrollView(
      key: PageStorageKey(('air', scene, language)),
      primary: false,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Image.asset(
                'assets/inspection/${scene.name}.jpg',
                fit: BoxFit.cover,
                semanticLabel: title,
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '${context.tr(LocaleKeys.inspectionStep, args: ['$number'])} / $count',
            style: label,
          ),
          Text(
            title,
            style: base.copyWith(
              fontSize: 23,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 12),
          Container(
            decoration: colors.panel(),
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    InspectionListenButton(step: step, language: language),
                    const InspectionSpeedButton(),
                    if (locale != 'en')
                      StudyAction(
                        onTap: onChangeLanguage,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            StudyIcon(
                              AppLogos.language,
                              colors.muted,
                              size: 20,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                context.tr(
                                  language == 'en'
                                      ? LocaleKeys.airTranslation
                                      : LocaleKeys.airEnglish,
                                ),
                                style: small.copyWith(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(text, style: base),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (language == 'en' && step.pronunciation.isNotEmpty) ...[
            StudyDisclosure(
              title: context.tr(LocaleKeys.inspectionPronunciation),
              preview: step.pronunciation,
              expanded: showPronunciation.value,
              onToggle:
                  () => showPronunciation.value = !showPronunciation.value,
              child: Text(
                step.pronunciation,
                style: small.copyWith(fontSize: 15),
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(context.tr(LocaleKeys.airGuide), style: small),
          const SizedBox(height: 10),
        ],
      ),
    );
  }
}
