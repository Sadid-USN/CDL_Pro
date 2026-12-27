import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:flutter/widgets.dart';

class StudyTimeline extends StatelessWidget {
  const StudyTimeline({super.key, required this.fraction});
  final double fraction;
  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: fraction),
    duration:
        MediaQuery.disableAnimationsOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 320),
    curve: Curves.easeOutCubic,
    builder: (_, value, _) => _Timeline(fraction: value),
  );
}

class _Timeline extends StatelessWidget {
  const _Timeline({required this.fraction});
  final double fraction;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    const count = 25;
    return Row(
      children: [
        for (int i = 0; i < count; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: ColoredBox(
                  color: colors.muted.withValues(alpha: .24),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: (fraction * count - i).clamp(0.0, 1.0),
                    child: const DecoratedBox(
                      decoration: BoxDecoration(gradient: StudyTheme.action),
                      child: SizedBox(height: 8),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
