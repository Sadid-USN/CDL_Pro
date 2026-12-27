import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/domain/models/pre_trip_inspection_model.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/inspection_speech_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

InspectionSpeechCubit useInspectionSpeech(
  BuildContext context,
  PreTripChapter chapter,
) {
  final speech = context.read<InspectionSpeechCubit>();
  final active = TickerMode.valuesOf(context).enabled;
  final lifecycle = useAppLifecycleState();
  final lang = context.locale.languageCode;
  useEffect(() {
    if (!active || lifecycle != AppLifecycleState.resumed) speech.stop();
    return speech.stop;
  }, [active, lifecycle, lang, chapter, speech]);
  return speech;
}

class InspectionListenButton extends StatelessWidget {
  const InspectionListenButton({
    super.key,
    required this.step,
    required this.language,
    this.chapterId,
  });
  final PreTripStep step;
  final String language;
  final int? chapterId;
  @override
  Widget build(BuildContext context) {
    final text = step.textFor(language);
    final colors = StudyTheme.of(context);
    final status = context.select(
      (InspectionSpeechCubit speech) => speech.statusFor(text, language),
    );
    final reading = status == SpeechStatus.reading;
    final caption = context.tr(
      reading ? LocaleKeys.airStop : LocaleKeys.airListen,
    );
    final showLanguage =
        chapterId != null && context.locale.languageCode != 'en';
    final label = TextStyle(
      inherit: false,
      color: colors.accent,
      fontWeight: FontWeight.w800,
      fontSize: 15,
      height: 1.35,
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        StudyAction(
          decoration: colors.panel(radius: 14, highlighted: true),
          onTap:
              () => context.read<InspectionSpeechCubit>().toggle(
                text,
                language,
                scene: step.scene,
                chapterId: chapterId,
              ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                StudyIcon(
                  reading ? AppLogos.stop : AppLogos.listen,
                  colors.accent,
                  size: 23,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    showLanguage
                        ? '$caption · ${language.toUpperCase()}'
                        : caption,
                    style: label,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (status == SpeechStatus.unavailable)
          Text(
            context.tr(LocaleKeys.airUnavailable),
            style: label.copyWith(
              color: colors.error,
              fontWeight: FontWeight.w400,
            ),
          ),
      ],
    );
  }
}

class InspectionSpeedButton extends StatelessWidget {
  const InspectionSpeedButton({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final speed = context.select((InspectionSpeechCubit c) => c.state.speed);
    final normal = speed == InspectionSpeed.normal;
    return StudyAction(
      label: context.tr(LocaleKeys.inspectionSpeed),
      decoration: colors.panel(radius: 14, highlighted: !normal),
      onTap: context.read<InspectionSpeechCubit>().cycleSpeed,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 66),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: AnimatedSwitcher(
            duration:
                MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 160),
            child: Text(
              speed.label,
              key: ValueKey(speed),
              style: TextStyle(
                inherit: false,
                fontSize: 16,
                height: 1.2,
                fontWeight: FontWeight.w800,
                color: normal ? colors.text : colors.accent,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
