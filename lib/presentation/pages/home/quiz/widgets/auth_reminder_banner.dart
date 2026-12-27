import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/navigation_utils.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:cdl_pro/router/routes.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AuthReminderBanner extends StatelessWidget {
  const AuthReminderBanner({super.key});
  @override
  Widget build(BuildContext context) {
    if (context.read<CDLTestsBloc>().uid != null) {
      return const SizedBox.shrink();
    }
    final colors = StudyTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: StudyAction(
        decoration: colors.panel(highlighted: true, radius: 14),
        onTap: () {
          context.read<CDLTestsBloc>().add(const SaveQuizProgressEvent());
          navigateToPage(
            context,
            clearStack: true,
            route: const MainRoute(children: [ProfileRoute()]),
          );
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              StudyIcon(AppLogos.profile, colors.accent, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  context.tr(LocaleKeys.catalogGuest),
                  style: TextStyle(
                    inherit: false,
                    color: colors.text,
                    fontSize: 13,
                    height: 1.3,
                  ),
                ),
              ),
              StudyIcon(AppLogos.chevron, colors.accent, size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
