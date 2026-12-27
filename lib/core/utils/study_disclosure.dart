import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:flutter/widgets.dart';
import 'study_action.dart';

class StudyDisclosure extends StatelessWidget {
  const StudyDisclosure({
    super.key,
    required this.title,
    required this.preview,
    required this.expanded,
    required this.onToggle,
    required this.child,
  });

  final String title, preview;
  final bool expanded;
  final VoidCallback onToggle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final duration =
        MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 230);
    final showPreview =
        !expanded && MediaQuery.textScalerOf(context).scale(14) <= 21;
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          expanded: expanded,
          child: StudyAction(
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    child: Row(
                      children: [
                        Flexible(
                          flex: showPreview ? 1 : 4,
                          child: Text(
                            title,
                            style: TextStyle(
                              inherit: false,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: expanded ? colors.accent : colors.text,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        if (showPreview)
                          Expanded(
                            flex: 2,
                            child: Text(
                              preview,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                inherit: false,
                                fontSize: 14,
                                color: colors.muted,
                              ),
                            ),
                          )
                        else
                          const Spacer(),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: expanded ? 0.25 : 0,
                    duration: duration,
                    curve: Curves.easeOutCubic,
                    child: StudyIcon(
                      AppLogos.chevron,
                      expanded ? colors.accent : colors.muted,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (expanded)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
            child: child,
          ),
      ],
    );
    return DecoratedBox(
      decoration: colors.panel(radius: 16, highlighted: expanded),
      child:
          duration == Duration.zero
              ? content
              : AnimatedSize(
                alignment: Alignment.topCenter,
                duration: duration,
                curve: Curves.easeOutCubic,
                child: content,
              ),
    );
  }
}
