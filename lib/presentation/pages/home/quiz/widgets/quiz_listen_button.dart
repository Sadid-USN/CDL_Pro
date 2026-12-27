import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/inspection_speech_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class QuizListenButton extends StatelessWidget {
  const QuizListenButton({super.key, required this.text, this.letter});
  final String text;
  final String? letter;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final language = context.locale.languageCode;
    final reading = context.select(
      (InspectionSpeechCubit speech) =>
          speech.statusFor(text, language) == SpeechStatus.reading,
    );
    final question = letter == null;
    return SizedBox.square(
      dimension: 48,
      child: StudyAction(
        label:
            reading
                ? context.tr(LocaleKeys.airStop)
                : question
                ? context.tr(LocaleKeys.listenQuestion)
                : context.tr(LocaleKeys.listenAnswer, args: [letter!]),
        decoration:
            question || reading
                ? colors.panel(radius: 15, highlighted: true)
                : null,
        onTap:
            () => context.read<InspectionSpeechCubit>().toggle(text, language),
        child: Center(
          child: StudyIcon(
            reading ? AppLogos.stop : AppLogos.listen,
            reading || question ? colors.accent : colors.muted,
            size: question ? 25 : 21,
          ),
        ),
      ),
    );
  }
}
