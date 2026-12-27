import 'dart:math' as math;
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

class TruckScene extends StatelessWidget {
  const TruckScene({
    super.key,
    this.animation = const AlwaysStoppedAnimation(.78),
  });
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final width = box.maxWidth;
      return AnimatedBuilder(
        animation: animation,
        child: RepaintBoundary(
          child: SvgPicture.asset(
            AppLogos.homeTruck,
            excludeFromSemantics: true,
          ),
        ),
        builder: (context, truck) {
          final t = animation.value;
          final entrance = const Interval(
            0,
            .62,
            curve: Curves.easeOutCubic,
          ).transform(t);
          final size = 192 + (width * .64 - 192) * entrance;
          final dx = width * (.032 * entrance - .09 * math.sin(t * math.pi));
          final dy =
              width * (-.055 * entrance) +
              math.sin(t * math.pi * 10) * entrance * 1.15;
          return CustomPaint(
            painter: _Highway(t),
            child: Center(
              child: Transform.translate(
                offset: Offset(dx, dy),
                child: SizedBox(
                  width: size,
                  height: size * 260 / 320,
                  child: CustomPaint(
                    foregroundPainter: _Reflections(t),
                    child: truck,
                  ),
                ),
              ),
            ),
          );
        },
      );
    },
  );
}

class _Highway extends CustomPainter {
  const _Highway(this.t);
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    const colors = StudyTheme.dark;
    final fade = const Interval(0, .29).transform(t);
    if (fade == 0) return;
    canvas.translate(size.width / 2, size.height / 2);
    canvas.scale(size.width / 400);
    final paint = Paint();
    const sun = Offset(61, -78);
    paint.shader = RadialGradient(
      colors: [
        colors.accent.withValues(alpha: .44 * fade),
        colors.background.withValues(alpha: 0),
      ],
    ).createShader(Rect.fromCircle(center: sun, radius: 140));
    canvas.drawCircle(sun, 140, paint);
    paint.shader = null;
    final radius = 54 * fade;
    canvas.drawCircle(
      sun,
      radius,
      paint
        ..shader = StudyTheme.action.createShader(
          Rect.fromCircle(center: sun, radius: radius),
        ),
    );
    paint.shader = null;
    for (int layer = 0; layer < 2; layer++) {
      final path = Path()..moveTo(-200, -33);
      for (int i = -6; i <= 7; i++) {
        path.lineTo(
          i * 46 - t * (layer + 1) * 32,
          -38 + layer * 31 + math.sin(i * 4.5 + layer) * 25,
        );
      }
      path
        ..lineTo(220, 37)
        ..lineTo(-200, -33)
        ..close();
      final color = layer == 0 ? colors.heroStart : colors.surface;
      paint.shader = LinearGradient(
        colors: [
          color.withValues(alpha: 0),
          color.withValues(alpha: fade),
          color.withValues(alpha: fade),
          color.withValues(alpha: 0),
        ],
        stops: const [0, .21, .79, 1],
      ).createShader(const Rect.fromLTRB(-200, 0, 200, 1));
      canvas.drawPath(path, paint);
    }
    canvas.save();
    canvas.transform(Matrix4.identity().storage..[1] = .17);
    final bounds = const Rect.fromLTRB(-200, 0, 200, 84);
    Shader stripe(Color color) => LinearGradient(
      colors: [
        color.withValues(alpha: 0),
        color.withValues(alpha: fade),
        color.withValues(alpha: fade),
        color.withValues(alpha: 0),
      ],
      stops: const [0, .24, .76, 1],
    ).createShader(bounds);
    canvas.drawRect(bounds, paint..shader = stripe(colors.surface));
    canvas.drawRect(
      const Rect.fromLTRB(-200, 76, 200, 78),
      paint..shader = stripe(colors.accent),
    );
    paint.shader = stripe(colors.muted);
    for (double x = -265 + (1 - t) * 420 % 76; x < 200; x += 76) {
      canvas.drawRect(Rect.fromLTWH(x, 60, 40, 3), paint);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Highway old) => old.t != t;
}

class _Reflections extends CustomPainter {
  const _Reflections(this.t);
  final double t;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 320);
    final paint = Paint();
    double pulse(double center) => math.exp(-math.pow((t - center) / .058, 2));
    final light = (pulse(.34) + pulse(.65)).clamp(0.0, 1.0);
    const gold = Color(0xffffe6a2);
    for (final lamp in const [Offset(233, 171), Offset(297, 168)]) {
      final beam =
          Path()
            ..moveTo(lamp.dx, lamp.dy - 3)
            ..relativeLineTo(117, 6)
            ..relativeLineTo(0, 40)
            ..lineTo(lamp.dx, lamp.dy + 4)
            ..close();
      paint.shader = LinearGradient(
        colors: [gold.withValues(alpha: .6 * light), gold.withValues(alpha: 0)],
      ).createShader(beam.getBounds());
      canvas.drawPath(beam, paint);
      final glow = Rect.fromCircle(center: lamp, radius: 30);
      paint.shader = RadialGradient(
        colors: [
          StudyTheme.light.surface.withValues(alpha: light),
          gold.withValues(alpha: .55 * light),
          gold.withValues(alpha: 0),
        ],
        stops: const [0, .34, 1],
      ).createShader(glow);
      canvas.drawOval(glow, paint);
    }
    canvas.save();
    canvas.clipPath(
      Path()
        ..moveTo(197, 84)
        ..quadraticBezierTo(196, 80, 201, 80)
        ..lineTo(245, 77)
        ..quadraticBezierTo(249, 77, 250, 82)
        ..lineTo(261, 119)
        ..lineTo(209, 124)
        ..close(),
    );
    final x =
        175 +
        128 * const Interval(.29, .68, curve: Curves.easeInOut).transform(t);
    paint
      ..shader = null
      ..color = StudyTheme.light.surface.withValues(alpha: .62)
      ..strokeWidth = 10;
    canvas.drawLine(Offset(x, 75), Offset(x - 27, 129), paint);
    canvas.drawLine(
      Offset(x + 12, 75),
      Offset(x - 15, 129),
      paint..strokeWidth = 3,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Reflections old) => old.t != t;
}
