import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:flutter/widgets.dart';
import 'study_action.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

enum StudyCardLayout { row, tile }

class StudyCard extends HookWidget {
  const StudyCard({
    super.key,
    required this.title,
    required this.onTap,
    this.icon,
    this.leading,
    this.subtitle,
    this.titleDetail,
    this.metric,
    this.footer,
    this.locked = false,
    this.layout = StudyCardLayout.row,
    this.compact = false,
    this.featured = false,
    this.iconExtent,
  });

  final String title;
  final String? icon, subtitle, titleDetail;
  final Widget? leading;
  final Widget? metric;
  final Widget? footer;
  final VoidCallback? onTap;
  final StudyCardLayout layout;
  final bool locked, compact, featured;
  final double? iconExtent;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final tile = layout == StudyCardLayout.tile;
    final pressed = useState(false);
    final motion =
        (tile || compact) && !MediaQuery.disableAnimationsOf(context);
    final size = iconExtent ?? (tile ? (compact ? 34.0 : 44.0) : 60.0);
    final leading =
        this.leading ??
        (icon == null
            ? null
            : Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: colors.panel(
                radius: tile ? 13 : 15,
                highlighted: true,
              ),
              child: StudyIcon(
                icon!,
                colors.accent,
                size: tile ? (compact ? 25 : 30) : size * .6,
              ),
            ));
    final trailing = StudyIcon(
      locked ? AppLogos.lockClosed : AppLogos.chevron,
      locked || featured ? colors.accent : colors.muted,
      size: tile ? 20 : 22,
    );
    final heading = TextStyle(
      inherit: false,
      color: colors.text,
      fontSize:
          compact
              ? (tile ? 14 : 16)
              : tile
              ? 16
              : 18,
      height: 1.16,
      fontWeight: FontWeight.w700,
    );
    final content = Column(
      crossAxisAlignment:
          metric == null
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.stretch,
      mainAxisSize: tile ? MainAxisSize.max : MainAxisSize.min,
      children: [
        if (tile) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [if (leading != null) leading, trailing],
          ),
          SizedBox(height: compact ? 4 : 9),
        ],
        if (metric == null && titleDetail == null)
          Text(title, style: heading)
        else
          Wrap(
            spacing: 6,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Wrap(
                spacing: 6,
                children: [
                  Text(title, style: heading),
                  if (titleDetail != null) Text(titleDetail!, style: heading),
                ],
              ),
              if (metric != null) metric!,
            ],
          ),
        if (tile) const Spacer(),
        if (subtitle != null) ...[
          SizedBox(height: compact ? 3 : 5),
          Text(
            subtitle!,
            style: TextStyle(
              inherit: false,
              color: colors.muted,
              height: 1.22,
              fontSize: tile ? (compact ? 12 : 13) : 14,
            ),
          ),
        ],
        if (footer != null) ...[SizedBox(height: compact ? 4 : 8), footer!],
      ],
    );
    final action = StudyAction(
      onHighlightChanged: motion ? (active) => pressed.value = active : null,
      onTap: onTap,
      decoration: colors.panel(
        gradient:
            tile
                ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(colors.surface, colors.heroStart, .55)!,
                    colors.surface,
                    Color.lerp(colors.surface, colors.heroEnd, .38)!,
                  ],
                )
                : featured
                ? colors.hero
                : null,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: tile ? (compact ? 7 : 12) : 15,
          vertical: compact ? (tile ? 7 : 10) : (tile ? 12 : 15),
        ),
        child:
            tile
                ? content
                : Row(
                  children: [
                    if (leading != null) ...[
                      leading,
                      const SizedBox(width: 14),
                    ],
                    Expanded(child: content),
                    const SizedBox(width: 8),
                    trailing,
                  ],
                ),
      ),
    );
    if (!motion) return action;
    return AnimatedScale(
      scale: pressed.value ? .98 : 1,
      duration: const Duration(milliseconds: 120),
      curve: Curves.easeOutCubic,
      child: action,
    );
  }
}
