import '../profile/widgets/user_avatar.dart';
import 'widgets/version_footer.dart';
import 'package:auto_route/auto_route.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/extensions/app_language_ext.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/core/utils/study_card.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';
import 'package:cdl_pro/presentation/blocs/purchase/purchase.dart';
import 'package:cdl_pro/presentation/blocs/settings_bloc/settings.dart';
import 'package:cdl_pro/router/routes.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../home/main_tab.dart';
import '../home/quiz/widgets/catalog_header.dart';
import '../home/quiz/widgets/premium_bottom_sheet.dart';
import 'widgets/settings_picker.dart';

@RoutePage()
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final language = context.select((SettingsBloc b) => b.state.selectedLang);
    final dark = context.select((SettingsBloc b) => b.state.isDarkMode);
    final user = context.select((ProfileBloc b) => b.state.signedInUser);
    final name = user?.profileName ?? "";
    final premium = context.select((PurchaseBloc b) => b.state.isPremium);
    void openDocument(PolicyType type) =>
        context.router.push(PolicyRoute(type: type));
    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        primary: false,
        key: const PageStorageKey('settings'),
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CatalogHeader(
                  title: context.tr(LocaleKeys.settings),
                  onBack:
                      () =>
                          context.tabsRouter.setActiveIndex(MainTab.home.index),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
                  child: Text(
                    context.tr(LocaleKeys.settingsSubtitle),
                    style: TextStyle(
                      inherit: false,
                      color: colors.muted,
                      fontSize: 15,
                      height: 1.3,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    children: [
                      StudyCard(
                        featured: true,
                        icon: AppLogos.profile,
                        leading:
                            user == null
                                ? null
                                : UserAvatar(user: user, size: 60),
                        title:
                            name.isEmpty
                                ? context.tr(LocaleKeys.settingsAccount)
                                : name,
                        subtitle:
                            user == null
                                ? context.tr(LocaleKeys.settingsGuest)
                                : (user.email?.isNotEmpty ?? false)
                                ? user.email
                                : context.tr(LocaleKeys.settingsSignedIn),
                        onTap:
                            () => context.tabsRouter.setActiveIndex(
                              MainTab.profile.index,
                            ),
                      ),
                      const SizedBox(height: 18),
                      for (final item in [
                        (
                          AppLogos.language,
                          LocaleKeys.language,
                          language.nativeName,
                          () => SettingsPanel.language.show(context),
                        ),
                        (
                          dark ? AppLogos.darkTheme : AppLogos.lightTheme,
                          LocaleKeys.appearance,
                          context.tr(dark ? LocaleKeys.dark : LocaleKeys.light),
                          () => SettingsPanel.appearance.show(context),
                        ),
                        (
                          AppLogos.privacyPolicyIcon,
                          LocaleKeys.settingsPrivacy,
                          context.tr(LocaleKeys.settingsPrivacyDetail),
                          () => openDocument(PolicyType.privacyPolicy),
                        ),
                        (
                          AppLogos.termOfUse,
                          LocaleKeys.termsOfUse,
                          context.tr(LocaleKeys.settingsTermsDetail),
                          () => openDocument(PolicyType.termsOfUse),
                        ),
                      ])
                        Padding(
                          padding: const EdgeInsets.only(bottom: 11),
                          child: StudyCard(
                            compact: true,
                            iconExtent: 46,
                            icon: item.$1,
                            title: context.tr(item.$2),
                            subtitle: item.$3,
                            onTap: item.$4,
                          ),
                        ),
                      if (!premium)
                        StudyCard(
                          compact: true,
                          iconExtent: 46,
                          icon: AppLogos.lockClosed,
                          title: context.tr(LocaleKeys.purchasePremium),
                          subtitle: context.tr(LocaleKeys.premiumAccessTitle),
                          onTap: () => PremiumBottomSheet.show(context),
                        )
                      else
                        Text(
                          context.tr(LocaleKeys.premiumActive),
                          style: TextStyle(
                            inherit: false,
                            fontWeight: FontWeight.w700,
                            color: colors.success,
                            fontSize: 16,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
          const SliverFillRemaining(
            hasScrollBody: false,
            child: Align(
              alignment: Alignment.bottomCenter,
              child: VersionFooter(),
            ),
          ),
        ],
      ),
    );
  }
}
