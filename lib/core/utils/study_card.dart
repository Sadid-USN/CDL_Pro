import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:flutter/widgets.dart';
import 'study_action.dart';

enum StudyCardLayout { row, tile }

class StudyCard extends StatelessWidget {
  const StudyCard({
    super.key,
    required this.title,
    required this.onTap,
    this.icon,
    this.subtitle,
    this.footer,
    this.locked = false,
    this.layout = StudyCardLayout.row,
    this.compact = false,
  });

  final String title;
  final String? icon, subtitle;
  final Widget? footer;
  final VoidCallback? onTap;
  final StudyCardLayout layout;
  final bool locked, compact;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final tile = layout == StudyCardLayout.tile;
    final size = tile ? (compact ? 38.0 : 44.0) : 60.0;
    final leading =
        icon == null
            ? null
            : Container(
              width: size,
              height: size,
              alignment: Alignment.center,
              decoration: colors.panel(
                radius: tile ? 13 : 15,
                highlighted: true,
              ),
              child: StudyIcon(icon!, colors.accent, size: tile ? 29 : 36),
            );
    final trailing = StudyIcon(
      locked ? AppLogos.lockClosed : AppLogos.chevron,
      locked ? colors.accent : colors.muted,
      size: tile ? 20 : 22,
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: tile ? MainAxisSize.max : MainAxisSize.min,
      children: [
        if (tile) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [if (leading != null) leading, trailing],
          ),
          const SizedBox(height: 9),
        ],
        Text(
          title,
          style: TextStyle(
            inherit: false,
            color: colors.text,
            fontSize: tile ? (compact ? 14 : 16) : 18,
            height: 1.16,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (tile) const Spacer(),
        if (subtitle != null) ...[
          const SizedBox(height: 5),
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
        if (footer != null) ...[const SizedBox(height: 8), footer!],
      ],
    );
    return StudyAction(
      onTap: onTap,
      decoration: colors.panel(),
      child: Padding(
        padding: EdgeInsets.all(tile ? (compact ? 9 : 12) : 15),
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
  }
}
