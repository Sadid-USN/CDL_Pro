import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/extensions/app_language_ext.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/settings_bloc/settings.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum SettingsPanel {
  language,
  appearance;

  Future<void> show(BuildContext context) async {
    final bloc = context.read<SettingsBloc>();
    final state = bloc.state;
    final choice = await showModalBottomSheet<AbstractSettingsEvent>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      sheetAnimationStyle:
          MediaQuery.disableAnimationsOf(context)
              ? AnimationStyle.noAnimation
              : null,
      builder: (_) => _SettingsPicker(panel: this, state: state),
    );
    if (choice == null || !context.mounted || bloc.isClosed) return;
    if (choice is ChangeLanguage) {
      await context.setLocale(choice.newLanguage.locale);
    }
    if (!bloc.isClosed) bloc.add(choice);
  }
}

class _SettingsPicker extends StatelessWidget {
  const _SettingsPicker({required this.panel, required this.state});
  final SettingsPanel panel;
  final SettingsState state;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final language = panel == SettingsPanel.language;
    Widget option(
      String title,
      String icon,
      bool selected,
      AbstractSettingsEvent event,
    ) => Padding(
      padding: const EdgeInsets.only(top: 10),
      child: StudyAction(
        selected: selected,
        decoration: colors.panel(highlighted: selected, radius: 16),
        onTap: () => Navigator.pop(context, event),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              StudyIcon(icon, colors.accent),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    inherit: false,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: colors.text,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (selected)
                StudyIcon(AppLogos.check, colors.accent)
              else
                Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.muted, width: 1.5),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
    return Container(
      constraints: const BoxConstraints(maxWidth: 560),
      decoration: BoxDecoration(
        color: colors.background,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        context.tr(
                          language
                              ? LocaleKeys.language
                              : LocaleKeys.appearance,
                        ),
                        style: TextStyle(
                          inherit: false,
                          color: colors.text,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  StudyAction(
                    label: MaterialLocalizations.of(context).closeButtonTooltip,
                    onTap: () => Navigator.pop(context),
                    decoration: colors.panel(radius: 15),
                    child: Center(
                      child: StudyIcon(AppLogos.close, colors.muted, size: 22),
                    ),
                  ),
                ],
              ),
              if (language)
                for (final lang in AppLanguage.values)
                  option(
                    lang.nativeName,
                    AppLogos.language,
                    lang == state.selectedLang,
                    ChangeLanguage(lang),
                  )
              else
                for (final dark in [false, true])
                  option(
                    context.tr(dark ? LocaleKeys.dark : LocaleKeys.light),
                    dark ? AppLogos.darkTheme : AppLogos.lightTheme,
                    dark == state.isDarkMode,
                    ChangeTheme(isDarkMode: dark),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
