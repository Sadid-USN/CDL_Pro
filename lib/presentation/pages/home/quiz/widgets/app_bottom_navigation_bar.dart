import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import '../../main_tab.dart';
import 'rive_tab_icon.dart';

class AppBottomNavigationBar extends StatelessWidget {
  const AppBottomNavigationBar({
    super.key,
    required this.activeTab,
    required this.onTab,
  });

  final MainTab activeTab;
  final ValueChanged<MainTab> onTab;

  static const _items = [
    (MainTab.home, AppLogos.home, LocaleKeys.home),
    (MainTab.tests, AppLogos.cdlTests, LocaleKeys.tests),
    (MainTab.settings, AppLogos.settings, LocaleKeys.settings),
  ];

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final index = _items.indexWhere((item) => item.$1 == activeTab);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final slide =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 360);
    final fade =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 260);

    return SafeArea(
      top: false,
      minimum: const EdgeInsets.fromLTRB(12, 6, 12, 10),
      child: DecoratedBox(
        decoration: colors.panel(radius: 24),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Stack(
            children: [
              Positioned.fill(
                child: IgnorePointer(
                  child: AnimatedOpacity(
                    opacity: index < 0 ? 0 : 1,
                    duration: fade,
                    child: AnimatedAlign(
                      duration: slide,
                      curve: Curves.easeInOutSine,
                      alignment: AlignmentDirectional(
                        index < 0 ? 0 : 2 * index / (_items.length - 1) - 1,
                        0,
                      ),
                      child: FractionallySizedBox(
                        widthFactor: 1 / _items.length,
                        heightFactor: 1,
                        child: DecoratedBox(
                          key: const ValueKey('tab-indicator'),
                          decoration: colors.panel(
                            highlighted: true,
                            radius: 16,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final (tab, icon, title) in _items)
                    Expanded(
                      child: _TabButton(
                        tab: tab,
                        icon: icon,
                        title: context.tr(title),
                        selected: activeTab == tab,
                        duration: fade,
                        onTap: () => onTab(tab),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  const _TabButton({
    required this.tab,
    required this.icon,
    required this.title,
    required this.selected,
    required this.duration,
    required this.onTap,
  });

  final MainTab tab;
  final String icon, title;
  final bool selected;
  final Duration duration;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    return StudyAction(
      selected: selected,
      showInk: false,
      onTap: selected ? null : onTap,
      decoration: const BoxDecoration(
        borderRadius: BorderRadius.all(Radius.circular(16)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: TweenAnimationBuilder<double>(
          tween: Tween(end: selected ? 1.0 : 0.0),
          duration: duration,
          curve: Curves.easeInOut,
          builder: (context, progress, _) {
            final color = Color.lerp(colors.muted, colors.accent, progress)!;
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (selected && duration != Duration.zero)
                  RiveTabIcon(tab: tab, asset: icon, color: color)
                else
                  StudyIcon(icon, color),
                const SizedBox(height: 3),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    inherit: false,
                    fontWeight: FontWeight.lerp(
                      FontWeight.w500,
                      FontWeight.w700,
                      progress,
                    ),
                    color: color,
                    fontSize: 12,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
