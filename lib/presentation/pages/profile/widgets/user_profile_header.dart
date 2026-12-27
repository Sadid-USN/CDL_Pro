import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'user_avatar.dart';

class UserProfileHeader extends StatelessWidget {
  const UserProfileHeader({super.key, required this.user});
  final User user;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final email = user.email?.trim() ?? '';
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: colors.panel(gradient: colors.hero),
      child: Row(
        children: [
          UserAvatar(user: user, size: 64),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  user.profileName.isEmpty
                      ? context.tr(LocaleKeys.settingsAccount)
                      : user.profileName,
                  style: TextStyle(
                    inherit: false,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: colors.text,
                  ),
                ),
                if (email.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      email,
                      style: TextStyle(
                        inherit: false,
                        fontSize: 14,
                        color: colors.muted,
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    color: colors.success.withValues(alpha: .13),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      StudyIcon(AppLogos.check, colors.success, size: 16),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          context.tr(LocaleKeys.accountStatus),
                          style: TextStyle(
                            inherit: false,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: colors.success,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
