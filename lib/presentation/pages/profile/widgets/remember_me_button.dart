import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';

import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';

class RememberMeButton extends StatelessWidget {
  const RememberMeButton({
    super.key,
    required this.emailController,
    required this.passwordController,
  });
  final TextEditingController emailController, passwordController;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final checked = context.select((ProfileBloc b) => b.state.rememberMe);
    return StudyAction(
      selected: checked,
      onTap:
          () => context.read<ProfileBloc>().add(
            RememberMeChanged(
              rememberMe: !checked,
              email: emailController.text.trim(),
              password: passwordController.text,
            ),
          ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: colors.panel(radius: 6, highlighted: checked),
            child:
                checked
                    ? StudyIcon(AppLogos.check, colors.accent, size: 16)
                    : null,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              context.tr(LocaleKeys.rememberMe),
              style: TextStyle(
                inherit: false,
                color: colors.muted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
