import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/show_confirmation_dialog.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

class ResetButton extends StatelessWidget {
  const ResetButton({super.key});
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    return StudyAction(
      label: context.tr(LocaleKeys.resetQuiz),
      decoration: colors.panel(radius: 15),
      onTap:
          () => ExitConfirmationDialog.showAndHandle(
            context,
            resetQuizOnly: true,
          ),
      child: Center(child: StudyIcon(AppLogos.retry, colors.muted, size: 22)),
    );
  }
}
