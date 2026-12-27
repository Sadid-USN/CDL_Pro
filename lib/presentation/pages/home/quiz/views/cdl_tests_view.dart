import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/extensions/chapters_extentions.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/test_catalog_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import '../widgets/test_category_card.dart';
import '../widgets/catalog_header.dart';

class CDLTestsView extends StatelessWidget {
  const CDLTestsView({
    super.key,
    required this.state,
    required this.guest,
    required this.onProfile,
    required this.onBack,
    required this.onRetry,
    required this.onCategory,
  });
  final CatalogState state;
  final bool guest;
  final VoidCallback onProfile;
  final VoidCallback onBack, onRetry;
  final void Function(String, TestsDataModel) onCategory;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: Column(
            children: [
              CatalogHeader(
                title: context.tr(LocaleKeys.cdlTests),
                onBack: onBack,
                onProfile: onProfile,
              ),
              Expanded(
                child: SingleChildScrollView(
                  key: const PageStorageKey("catalog-categories"),
                  primary: false,
                  padding: const EdgeInsets.fromLTRB(16, 2, 16, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        context.tr(LocaleKeys.homeHint),
                        style: TextStyle(
                          inherit: false,
                          color: colors.muted,
                          fontSize: 15,
                        ),
                      ),
                      if (guest) ...[
                        const SizedBox(height: 10),
                        _GuestNotice(onLogin: onProfile),
                      ],
                      const SizedBox(height: 12),
                      switch (state) {
                        CatalogLoading() => const Padding(
                          padding: EdgeInsets.symmetric(vertical: 32),
                          child: Center(child: CdlProLoader()),
                        ),
                        CatalogFailed() => _Retry(
                          message: LocaleKeys.catalogError,
                          onRetry: onRetry,
                        ),
                        CatalogReady(:final data) => _CatalogBody(
                          data: data,
                          onRetry: onRetry,
                          onCategory: onCategory,
                        ),
                      },
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CatalogBody extends StatelessWidget {
  const _CatalogBody({
    required this.data,
    required this.onRetry,
    required this.onCategory,
  });
  final CatalogSnapshot data;
  final VoidCallback onRetry;
  final void Function(String, TestsDataModel) onCategory;
  @override
  Widget build(BuildContext context) {
    final model = data.model;
    if (model == null) {
      return _Retry(
        message:
            data.cached ? LocaleKeys.catalogNoCache : LocaleKeys.catalogEmpty,
        onRetry: onRetry,
      );
    }
    final chapters = model.chapters.toMap().entries.toList();
    return LayoutBuilder(
      builder: (context, constraints) {
        final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
        const gap = 10.0;
        final width = (constraints.maxWidth - gap) / 2;
        final columns = width >= 137 * scale ? 2 : 1;
        final narrow = columns == 2 && width < 155 * scale;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (data.cached)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  context.tr(LocaleKeys.catalogCached),
                  style: TextStyle(
                    inherit: false,
                    color: StudyTheme.of(context).muted,
                    fontSize: 14,
                  ),
                ),
              ),
            for (int i = 0; i < chapters.length; i += columns) ...[
              ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: columns == 2 ? (narrow ? 152 : 172) : 0,
                ),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (final item in chapters.skip(i).take(columns)) ...[
                        if (item != chapters[i]) const SizedBox(width: gap),
                        Expanded(
                          child: TestCategoryCard(
                            key: ValueKey(item.key),
                            category: item.key,
                            narrow: narrow,
                            reserveAvailability: chapters
                                .skip(i)
                                .take(columns)
                                .any(
                                  (entry) =>
                                      entry.value.questions.length !=
                                      entry.value.total,
                                ),
                            chapter: item.value,
                            onTap: () => onCategory(item.key, model),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ],
        );
      },
    );
  }
}

class _GuestNotice extends StatelessWidget {
  const _GuestNotice({required this.onLogin});
  final VoidCallback onLogin;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final hint = Text(
      context.tr(LocaleKeys.catalogGuest),
      style: TextStyle(
        inherit: false,
        fontSize: 13,
        height: 1.2,
        color: colors.text,
      ),
    );
    final login = Text(
      context.tr(LocaleKeys.signIn),
      style: TextStyle(
        inherit: false,
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: colors.accent,
      ),
    );
    final large = MediaQuery.textScalerOf(context).scale(14) > 17;
    return StudyAction(
      onTap: onLogin,
      decoration: colors.panel(radius: 14, highlighted: true),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          children: [
            StudyIcon(AppLogos.lockClosed, colors.accent, size: 22),
            const SizedBox(width: 9),
            if (large)
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [login, const SizedBox(height: 6), hint],
                ),
              )
            else ...[
              Expanded(child: hint),
              const SizedBox(width: 8),
              login,
            ],
          ],
        ),
      ),
    );
  }
}

class _Retry extends StatelessWidget {
  const _Retry({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    return Column(
      children: [
        Text(
          context.tr(message),
          textAlign: TextAlign.center,
          style: TextStyle(inherit: false, color: colors.text, fontSize: 16),
        ),
        const SizedBox(height: 14),
        StudyAction(
          onTap: onRetry,
          decoration: colors.panel(highlighted: true),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Text(
              context.tr(LocaleKeys.catalogRetry),
              style: TextStyle(
                inherit: false,
                color: colors.accent,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
