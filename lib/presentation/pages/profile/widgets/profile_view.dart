import 'package:cdl_pro/core/extensions/app_language_ext.dart';
import 'package:cdl_pro/presentation/blocs/settings_bloc/settings.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/core/utils/study_card.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';

import 'package:cdl_pro/presentation/blocs/account_navigation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import '../../home/quiz/widgets/catalog_header.dart';
import '../../settings/widgets/version_footer.dart';
import 'user_profile_header.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:cdl_pro/presentation/blocs/guest_transfer_cubit.dart';
import 'package:get_it/get_it.dart';
import 'guest_transfer_card.dart';
import 'delete_account_button.dart';
import 'account_results.dart';

class ProfileView extends StatelessWidget {
  const ProfileView({super.key, required this.user, required this.onBack});
  final User user;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final navigation = context.watch<AccountNavigation>();
    final section = navigation.state;
    final overview = section == AccountSection.overview;
    final title = switch (section) {
      AccountSection.overview => LocaleKeys.accountTitle,
      AccountSection.attempts => LocaleKeys.accountAttempts,
      AccountSection.progress => LocaleKeys.accountProgress,
    };
    return BlocProvider(
      key: ValueKey(user.uid),
      create:
          (_) =>
              GuestTransferCubit(GetIt.I<QuizProgressRepository>(), user.uid),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            CatalogHeader(
              title: context.tr(title),
              onBack: overview ? onBack : navigation.back,
            ),
            Expanded(
              child: switch (section) {
                AccountSection.overview => _Overview(user: user),
                _ => AccountResults(uid: user.uid, section: section),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Overview extends StatelessWidget {
  const _Overview({required this.user});
  final User user;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final nav = context.read<AccountNavigation>();
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 18),
          sliver: SliverList.list(
            children: [
              Text(
                context.tr(LocaleKeys.accountSaving),
                style: TextStyle(
                  inherit: false,
                  color: colors.muted,
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 14),
              UserProfileHeader(user: user),
              const GuestTransferCard(),
              const SizedBox(height: 18),
              Text(
                context.tr(LocaleKeys.accountResults),
                style: TextStyle(
                  inherit: false,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: colors.text,
                ),
              ),
              const SizedBox(height: 12),
              StudyCard(
                compact: true,
                iconExtent: 46,
                icon: AppLogos.progress,
                title: context.tr(LocaleKeys.accountProgress),
                subtitle: context.select(
                  (SettingsBloc b) => b.state.selectedLang.nativeName,
                ),
                onTap: () => nav.open(AccountSection.progress),
              ),
              const SizedBox(height: 10),
              StudyCard(
                compact: true,
                iconExtent: 46,
                icon: AppLogos.cdlTests,
                title: context.tr(LocaleKeys.accountAttempts),
                subtitle: context.tr(LocaleKeys.accountLatest),
                onTap: () => nav.open(AccountSection.attempts),
              ),
            ],
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 24, 18, 0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                StudyAction(
                  decoration: BoxDecoration(
                    color: colors.error.withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: colors.error.withValues(alpha: .4),
                    ),
                  ),
                  onTap: () => context.read<ProfileBloc>().add(SignOut()),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        const SizedBox(width: 24),
                        Expanded(
                          child: Text(
                            context.tr(LocaleKeys.accountExit),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              inherit: false,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              color: colors.error,
                            ),
                          ),
                        ),
                        StudyIcon(AppLogos.logout, colors.error, size: 24),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                DeleteAccountButton(uid: user.uid),
                const VersionFooter(),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
