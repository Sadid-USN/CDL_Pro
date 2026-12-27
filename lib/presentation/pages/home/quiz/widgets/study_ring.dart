import 'dart:math' as math;
import 'package:easy_localization/easy_localization.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:flutter/widgets.dart';

class StudyRing extends StatelessWidget {
  const StudyRing({super.key, required this.fraction, this.tone, this.caption});
  final double fraction;
  final Color? tone;
  final String? caption;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final large = caption != null;
    final percent =
        large
            ? NumberFormat(
              '0.##',
              context.locale.languageCode,
            ).format(fraction * 100)
            : (fraction * 100).round().toString();
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: fraction),
      curve: Curves.easeOutCubic,
      duration:
          MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 480),
      builder:
          (_, value, child) => CustomPaint(
            painter: _Ring(value, colors, tone, large ? 13 : 7),
            child: child,
          ),
      child: SizedBox.square(
        dimension: large ? 178 : 80,
        child: Padding(
          padding: EdgeInsets.all(large ? 22 : 10),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '$percent%',
                  style: TextStyle(
                    inherit: false,
                    color: colors.text,
                    fontSize: large ? 44 : 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                if (caption != null)
                  Text(
                    caption!,
                    style: TextStyle(
                      inherit: false,
                      color: colors.muted,
                      fontSize: 14,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Ring extends CustomPainter {
  const _Ring(this.value, this.colors, this.tone, this.stroke);
  final Color? tone;
  final double value, stroke;
  final StudyTheme colors;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = (Offset.zero & size).deflate(stroke / 2);
    final paint =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = stroke
          ..color = colors.muted.withValues(alpha: .28);
    canvas.drawOval(rect, paint);
    if (value <= 0) return;
    if (tone == null) {
      paint.shader = StudyTheme.action.createShader(rect);
    } else {
      paint.color = tone!;
    }
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * value, false, paint);
  }

  @override
  bool shouldRepaint(_Ring old) =>
      old.value != value ||
      old.colors != colors ||
      old.stroke != stroke ||
      old.tone != tone;
}
