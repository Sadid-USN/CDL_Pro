import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

class PracticeCard extends StatelessWidget {
  const PracticeCard({super.key, required this.onStart});
  final VoidCallback onStart;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    return DecoratedBox(
      decoration: colors.panel(radius: 24, gradient: colors.hero),
      child: LayoutBuilder(
        builder: (context, limits) {
          final large =
              MediaQuery.textScalerOf(context).scale(16) > 21 ||
              limits.maxWidth < 265;
          final width = (limits.maxWidth * .44).clamp(0.0, 184.0);
          return Stack(
            alignment: Alignment.centerRight,
            children: [
              if (!large)
                Positioned(
                  right: 2,
                  top: 12,
                  bottom: 12,
                  width: width,
                  child: SvgPicture.asset(
                    AppLogos.homeTruck,
                    fit: BoxFit.contain,
                    excludeFromSemantics: true,
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  18,
                  20,
                  large ? 18 : width + 4,
                  20,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      context.tr(LocaleKeys.homePractice).toUpperCase(),
                      style: TextStyle(
                        inherit: false,
                        color: colors.accent,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .8,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      context.tr(LocaleKeys.homeTitle),
                      style: TextStyle(
                        inherit: false,
                        color: colors.text,
                        fontWeight: FontWeight.w800,
                        fontSize: 30,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      context.tr(LocaleKeys.homeHint),
                      style: TextStyle(
                        inherit: false,
                        color: colors.muted,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 14),
                    StudyPrimaryButton(
                      title: context.tr(LocaleKeys.homeStart),
                      onTap: onStart,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
