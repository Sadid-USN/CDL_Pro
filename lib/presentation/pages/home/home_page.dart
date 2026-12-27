import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../profile/widgets/user_avatar.dart';
import 'package:cdl_pro/presentation/blocs/inspection_cubit.dart';
import 'quiz/views/pre_trip_inspection_view.dart';
import 'package:auto_route/auto_route.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_card.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/settings_bloc/settings.dart';
import 'package:cdl_pro/router/routes.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'home_card_shine.dart';
import 'launch_intro.dart';
import 'practice_card.dart';
import 'main_tab.dart';

void openStudySection(BuildContext context, AppDataType type) {
  if (type == AppDataType.cdlTests) {
    context.tabsRouter.setActiveIndex(MainTab.tests.index);
    return;
  }
  if (type == AppDataType.tripInseption) {
    context.read<InspectionCubit>().open();
    return;
  }
  context.read<SettingsBloc>().add(ChangeType(type));
  context.router.push(const MainCategoryRoute());
}

@RoutePage()
class HomePage extends StatelessWidget {
  const HomePage({super.key});
  @override
  Widget build(BuildContext context) {
    final state = context.watch<InspectionCubit>().state;
    final user = context.select((ProfileBloc b) => b.state.signedInUser);
    return AnimatedSwitcher(
      duration:
          MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 230),
      switchInCurve: Curves.easeOutCubic,
      child:
          state.view == InspectionView.home
              ? HomeContent(
                user: user,
                onProfile:
                    () => context.tabsRouter.setActiveIndex(
                      MainTab.profile.index,
                    ),
                onOpen: (type) => openStudySection(context, type),
              )
              : PreTripInspectionView(
                state: state,
                onBack: context.read<InspectionCubit>().back,
              ),
    );
  }
}

class HomeContent extends HookWidget {
  const HomeContent({
    super.key,
    this.user,
    required this.onProfile,
    required this.onOpen,
  });
  final User? user;
  static bool _introPlayed = false;
  final VoidCallback onProfile;
  final ValueChanged<AppDataType> onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final shine = useAnimationController(
      duration: const Duration(milliseconds: 1650),
    );
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final visible = LaunchIntro.completeOf(context);
    useEffect(() {
      if (reduceMotion) shine.reset();
      if (visible && !_introPlayed) {
        _introPlayed = true;
        if (!reduceMotion) shine.forward();
      }
      return null;
    }, [reduceMotion, visible]);
    void tests() => onOpen(AppDataType.cdlTests);
    return SafeArea(
      bottom: false,
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: ListView(
            key: const PageStorageKey("home-sections"),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 20),
            children: [
              _HomeHeader(onProfile: onProfile, user: user),
              const SizedBox(height: 16),
              PracticeCard(onStart: tests),
              const SizedBox(height: 20),
              Semantics(
                header: true,
                child: Text(
                  context.tr(LocaleKeys.homeSections),
                  style: TextStyle(
                    inherit: false,
                    color: colors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 22,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              HomeCardShine(
                animation: shine,
                index: 0,
                child: StudyCard(
                  icon: AppLogos.cdlTests,
                  title: context.tr(LocaleKeys.cdlTests),
                  subtitle: context.tr(
                    LocaleKeys.homeCategories,
                    args: ['${Chapters.categoryCount}'],
                  ),
                  onTap: tests,
                ),
              ),
              const SizedBox(height: 12),
              HomeCardShine(
                animation: shine,
                index: 1,
                child: StudyCard(
                  icon: AppLogos.preTripInspection,
                  title: context.tr(LocaleKeys.preTripInspection),
                  subtitle: context.tr(LocaleKeys.homeInspection),
                  onTap: () => onOpen(AppDataType.tripInseption),
                ),
              ),
              const SizedBox(height: 12),
              HomeCardShine(
                animation: shine,
                index: 2,
                child: StudyCard(
                  icon: AppLogos.roadSigns,
                  title: context.tr(LocaleKeys.roadSigns),
                  subtitle: context.tr(LocaleKeys.homeSigns),
                  onTap: () => onOpen(AppDataType.roadSign),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({required this.onProfile, required this.user});
  final User? user;
  final VoidCallback onProfile;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    return Row(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SvgPicture.asset(
            AppLogos.homeMark,
            width: 42,
            height: 42,
            excludeFromSemantics: true,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Align(
            alignment: Alignment.centerLeft,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text.rich(
                TextSpan(
                  text: 'CDL ',
                  children: [
                    TextSpan(
                      text: 'PRO',
                      style: TextStyle(color: colors.accent),
                    ),
                  ],
                ),
                semanticsLabel: 'CDL Pro',
                style: TextStyle(
                  inherit: false,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: colors.text,
                ),
              ),
            ),
          ),
        ),
        StudyAction(
          label: context.tr(LocaleKeys.profile),
          onTap: onProfile,
          decoration: colors.panel(radius: 15),
          child: Center(
            child:
                user == null
                    ? StudyIcon(AppLogos.profile, colors.accent, size: 28)
                    : UserAvatar(user: user!, size: 42),
          ),
        ),
      ],
    );
  }
}
