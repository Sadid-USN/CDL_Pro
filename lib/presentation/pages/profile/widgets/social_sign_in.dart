import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/widgets.dart';

import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:flutter_svg/flutter_svg.dart';

class SocialSignIn extends StatelessWidget {
  const SocialSignIn({super.key});
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    Widget button(bool apple) => StudyAction(
      onTap: () {
        FocusScope.of(context).unfocus();
        context.read<ProfileBloc>().add(
          apple ? SignInWithAppleEvent() : SignInWithGoogle(),
        );
      },
      decoration: colors.panel(radius: 15),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (apple)
              StudyIcon(AppLogos.appleIcon, colors.text, size: 23)
            else
              SvgPicture.asset(
                AppLogos.googleIcon,
                width: 22,
                height: 22,
                excludeFromSemantics: true,
              ),
            const SizedBox(width: 9),
            Flexible(
              child: Text(
                apple ? 'Apple' : 'Google',
                style: TextStyle(
                  inherit: false,
                  fontSize: 16,
                  color: colors.text,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (defaultTargetPlatform != TargetPlatform.iOS) return button(false);
    if (MediaQuery.textScalerOf(context).scale(16) > 22) {
      return Column(
        children: [button(false), const SizedBox(height: 10), button(true)],
      );
    }
    return Row(
      children: [
        Expanded(child: button(false)),
        const SizedBox(width: 12),
        Expanded(child: button(true)),
      ],
    );
  }
}
