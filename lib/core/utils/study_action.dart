import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/haptic_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class StudyAction extends StatelessWidget {
  const StudyAction({
    super.key,
    required this.child,
    required this.onTap,
    this.decoration,
    this.label,
    this.selected,
    this.showInk = true,
    this.enableHaptics = true,
    this.onHighlightChanged,
  });
  final Widget child;
  final VoidCallback? onTap;
  final BoxDecoration? decoration;
  final String? label;
  final bool? selected;
  final bool showInk, enableHaptics;
  final ValueChanged<bool>? onHighlightChanged;
  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    button: true,
    selected: selected,
    label: label,
    child: Material(
      type: MaterialType.transparency,
      child: Ink(
        decoration: decoration,
        child: InkWell(
          borderRadius: decoration?.borderRadius?.resolve(
            Directionality.of(context),
          ),
          enableFeedback: false,
          onHighlightChanged: onHighlightChanged,
          splashFactory: showInk ? null : NoSplash.splashFactory,
          highlightColor: showInk ? null : Colors.transparent,
          onTap: enableHaptics ? HapticService.action(onTap) : onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: child,
          ),
        ),
      ),
    ),
  );
}

class StudyIcon extends StatelessWidget {
  const StudyIcon(this.asset, this.color, {super.key, this.size = 26});
  final String asset;
  final Color color;
  final double size;
  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    asset,
    width: size,
    height: size,
    excludeFromSemantics: true,
    colorFilter: ColorFilter.mode(color, BlendMode.srcIn),
  );
}

class StudyPrimaryButton extends StatelessWidget {
  const StudyPrimaryButton({
    super.key,
    required this.title,
    required this.onTap,
    this.enableHaptics = true,
    this.trailing,
  });
  final String title;
  final bool enableHaptics;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => StudyAction(
    enableHaptics: enableHaptics,
    onTap: onTap,
    decoration:
        onTap == null
            ? StudyTheme.of(context).panel(radius: 16)
            : StudyPrimaryLabel.decoration,
    child: StudyPrimaryLabel(
      title: title,
      trailing: trailing,
      enabled: onTap != null,
    ),
  );
}

class StudyPrimaryLabel extends StatelessWidget {
  const StudyPrimaryLabel({
    super.key,
    required this.title,
    this.trailing,
    this.enabled = true,
  });
  final bool enabled;
  final String title;
  final Widget? trailing;
  static final decoration = BoxDecoration(
    gradient: StudyTheme.action,
    borderRadius: BorderRadius.circular(16),
  );
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              inherit: false,
              color:
                  enabled
                      ? StudyTheme.buttonText
                      : StudyTheme.of(context).muted,
              fontWeight: FontWeight.w800,
              fontSize: 17,
            ),
          ),
        ),
        if (trailing != null) trailing!,
      ],
    ),
  );
}

class StudyOutlineButton extends StatelessWidget {
  const StudyOutlineButton({
    super.key,
    required this.title,
    required this.onTap,
  });
  final String title;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    return StudyAction(
      onTap: onTap,
      decoration: BoxDecoration(
        border: Border.all(color: colors.accent.withValues(alpha: .5)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Center(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              inherit: false,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: colors.accent,
            ),
          ),
        ),
      ),
    );
  }
}
