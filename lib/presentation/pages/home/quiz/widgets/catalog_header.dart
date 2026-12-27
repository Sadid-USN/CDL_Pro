import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class CatalogHeader extends StatelessWidget {
  const CatalogHeader({
    super.key,
    required this.title,
    required this.onBack,
    this.onProfile,
    this.trailing,
  });
  final Widget? trailing;
  final String title;
  final VoidCallback onBack;
  final VoidCallback? onProfile;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      child: Row(
        children: [
          StudyAction(
            label: MaterialLocalizations.of(context).backButtonTooltip,
            onTap: onBack,
            decoration: colors.panel(radius: 15),
            child: Center(child: StudyIcon(AppLogos.back, colors.muted)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: TextStyle(
                  inherit: false,
                  color: colors.text,
                  fontWeight: FontWeight.w800,
                  fontSize: 23,
                ),
              ),
            ),
          ),
          if (trailing != null) trailing!,
          if (onProfile != null)
            StudyAction(
              label: context.tr(LocaleKeys.profile),
              onTap: onProfile,
              decoration: colors.panel(radius: 15),
              child: Center(child: StudyIcon(AppLogos.profile, colors.accent)),
            ),
        ],
      ),
    );
  }
}
