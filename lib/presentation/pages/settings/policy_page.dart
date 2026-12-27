import 'package:auto_route/auto_route.dart';
import 'package:cdl_pro/core/constants/constants.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/app_launcher.dart';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/data/impl/policy_repository.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/policy_cubit.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import '../home/quiz/widgets/catalog_header.dart';

@RoutePage()
class PolicyPage extends StatelessWidget {
  const PolicyPage({super.key, required this.type});
  final PolicyType type;

  @override
  Widget build(BuildContext context) {
    final language = context.locale.languageCode;
    return BlocProvider(
      key: ValueKey((type, language)),
      create:
          (_) => PolicyCubit(
            () => PolicyRepository(
              GetIt.I<FirebaseFirestore>(),
            ).load(type, language),
          )..open(),
      child: PolicyView(type: type, onBack: () => context.router.maybePop()),
    );
  }
}

class PolicyView extends StatelessWidget {
  const PolicyView({super.key, required this.type, required this.onBack});
  final PolicyType type;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final privacy = type == PolicyType.privacyPolicy;
    final state = context.watch<PolicyCubit>().state;
    final document = state.document;
    final text = TextStyle(
      inherit: false,
      color: colors.text,
      fontSize: 16,
      height: 1.45,
    );
    final muted = text.copyWith(fontSize: 14, color: colors.muted);
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: CatalogHeader(
                    title: context.tr(
                      privacy
                          ? LocaleKeys.privacyPolicy
                          : LocaleKeys.termsOfUse,
                    ),
                    onBack: onBack,
                  ),
                ),
                if (state.status == LoadingStatus.loading)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(child: CdlProLoader()),
                  )
                else ...[
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                    sliver: SliverToBoxAdapter(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            decoration: colors.panel(gradient: colors.hero),
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              children: [
                                Container(
                                  width: 76,
                                  height: 76,
                                  alignment: Alignment.center,
                                  decoration: colors.panel(
                                    radius: 38,
                                    highlighted: true,
                                  ),
                                  child: StudyIcon(
                                    privacy
                                        ? AppLogos.privacyPolicyIcon
                                        : AppLogos.termOfUse,
                                    colors.accent,
                                    size: 42,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Semantics(
                                  header: true,
                                  child: Text(
                                    document?.title ??
                                        context.tr(
                                          state.status == LoadingStatus.error
                                              ? LocaleKeys.policyError
                                              : LocaleKeys.policyMissing,
                                        ),
                                    textAlign: TextAlign.center,
                                    style: text.copyWith(
                                      fontSize: 20,
                                      height: 1.24,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (document != null) ...[
                                  const SizedBox(height: 8),
                                  Text(
                                    context.tr(
                                      LocaleKeys.effectiveDate,
                                      namedArgs: {
                                        'effectiveDate': document.date,
                                      },
                                    ),
                                    textAlign: TextAlign.center,
                                    style: muted,
                                  ),
                                  if (document.cached)
                                    Text(
                                      context.tr(LocaleKeys.policyCached),
                                      style: muted,
                                      textAlign: TextAlign.center,
                                    ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          StudyAction(
                            onTap:
                                () => AppLauncher.openLinkUrl(
                                  privacy
                                      ? AppConstants.privacyPolicyUrl
                                      : AppConstants.tirmsOfUseUrl,
                                ),
                            decoration: colors.panel(
                              highlighted: true,
                              radius: 16,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(14),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      context.tr(LocaleKeys.policyOriginal),
                                      style: text.copyWith(
                                        color: colors.accent,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  StudyIcon(
                                    AppLogos.arrowRight,
                                    colors.accent,
                                    size: 22,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          if (document == null) ...[
                            const SizedBox(height: 12),
                            StudyPrimaryButton(
                              title: context.tr(LocaleKeys.catalogRetry),
                              onTap: context.read<PolicyCubit>().open,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (document != null)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverList.builder(
                        itemCount: document.sections.length,
                        itemBuilder: (context, index) {
                          final section = document.sections[index];
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: colors.panel(),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Semantics(
                                  header: true,
                                  child: Text(
                                    section.title,
                                    style: text.copyWith(
                                      fontWeight: FontWeight.w800,
                                      height: 1.25,
                                      fontSize: 17,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Text(section.content, style: text),
                              ],
                            ),
                          );
                        },
                      ),
                    ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      child: StudyOutlineButton(
                        title: context.tr(LocaleKeys.policyBack),
                        onTap: onBack,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
