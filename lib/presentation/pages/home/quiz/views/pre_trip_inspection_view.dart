import 'package:cdl_pro/presentation/blocs/inspection_speech_cubit.dart';
import '../widgets/air_brake_lesson.dart';
import 'package:cdl_pro/domain/models/pre_trip_inspection_model.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/core/utils/study_card.dart';
import 'package:cdl_pro/generated/codegen_loader.g.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/inspection_cubit.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../practice_card.dart';
import '../widgets/catalog_header.dart';
import '../widgets/inspection_material.dart';

class PreTripInspectionView extends StatelessWidget {
  const PreTripInspectionView({
    super.key,
    required this.state,
    required this.onBack,
  });
  final InspectionState state;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final chapter = state.selected;
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: Column(
            children: [
              CatalogHeader(
                title: context.tr(LocaleKeys.preTripInspection),
                onBack: onBack,
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration:
                      MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                  child:
                      chapter == null
                          ? _Sections(state: state)
                          : BlocProvider(
                            key: ValueKey(chapter.chapterId),
                            create: (_) => InspectionSpeechCubit(),
                            child:
                                chapter.chapterId == 1 &&
                                        chapter.steps.every(
                                          (s) => s.scene != null,
                                        )
                                    ? AirBrakeLesson(
                                      chapter: chapter,
                                      next: state.chapters.elementAtOrNull(
                                        state.chapters.indexOf(chapter) + 1,
                                      ),
                                    )
                                    : InspectionMaterial(
                                      chapter: chapter,
                                      chapters: state.chapters,
                                    ),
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

class _Sections extends StatelessWidget {
  const _Sections({required this.state});
  final InspectionState state;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final cubit = context.read<InspectionCubit>();
    final muted = TextStyle(
      inherit: false,
      fontSize: 14,
      height: 1.3,
      color: colors.muted,
    );
    final lang = context.locale.languageCode;
    return ListView(
      primary: false,
      key: const PageStorageKey('inspection-sections'),
      padding: const EdgeInsets.fromLTRB(16, 2, 16, 16),
      children: [
        if (lang != 'en') ...[
          Text(
            CodegenLoader.mapLocales['en']![LocaleKeys.preTripInspection]
                as String,
            style: muted,
          ),
          const SizedBox(height: 12),
        ],
        DecoratedBox(
          decoration: colors.panel(radius: 23, gradient: colors.hero),
          child: TruckBannerContent(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(LocaleKeys.inspectionPrep).toUpperCase(),
                  style: TextStyle(
                    inherit: false,
                    fontSize: 12,
                    height: 1.3,
                    letterSpacing: .5,
                    fontWeight: FontWeight.w800,
                    color: colors.accent,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  context.tr(LocaleKeys.homeInspection),
                  style: TextStyle(
                    inherit: false,
                    fontSize: 26,
                    height: 1.12,
                    fontWeight: FontWeight.w800,
                    color: colors.text,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        if (state.loading)
          const Center(child: CdlProLoader())
        else if (state.chapters.isEmpty) ...[
          Text(
            context.tr(
              state.failed
                  ? LocaleKeys.inspectionError
                  : LocaleKeys.inspectionEmpty,
            ),
            style: muted,
          ),
          const SizedBox(height: 12),
          StudyPrimaryButton(
            title: context.tr(LocaleKeys.catalogRetry),
            onTap: cubit.open,
          ),
        ] else ...[
          for (final chapter in state.chapters)
            Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: StudyCard(
                key: ValueKey('inspection-${chapter.chapterId}'),
                compact: true,
                icon: chapter.inspectionIcon,
                title: chapter.titleFor(lang),
                subtitle: context.tr(
                  LocaleKeys.inspectionSteps,
                  args: ['${chapter.steps.length}'],
                ),
                onTap: () => cubit.select(chapter.chapterId),
              ),
            ),
          if (state.cached)
            StudyAction(
              label: context.tr(LocaleKeys.catalogRetry),
              onTap: cubit.open,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      context.tr(LocaleKeys.inspectionOffline),
                      style: muted,
                    ),
                  ),
                  const SizedBox(width: 8),
                  StudyIcon(AppLogos.retry, colors.muted, size: 20),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
