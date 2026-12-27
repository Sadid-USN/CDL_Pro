import 'dart:async';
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
  });
  final Widget child;
  final VoidCallback? onTap;
  final BoxDecoration? decoration;
  final String? label;
  final bool? selected;
  final bool showInk;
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
          splashFactory: showInk ? null : NoSplash.splashFactory,
          highlightColor: showInk ? null : Colors.transparent,
          onTap:
              onTap == null
                  ? null
                  : () {
                    unawaited(HapticService.tap());
                    onTap!();
                  },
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
    this.trailing,
  });
  final String title;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => StudyAction(
    onTap: onTap,
    decoration: BoxDecoration(
      gradient: StudyTheme.action,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                inherit: false,
                color: StudyTheme.buttonText,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    ),
  );
}
