import 'dart:math' as math;

import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/generated/codegen_loader.g.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

import 'study_action.dart';

/// Use the full version for screens, compact for controls and thumbnails.
/// A null value means that the completion fraction is unknown.
class CdlProLoader extends HookWidget {
  const CdlProLoader({super.key, this.size = 96, this.value})
    : assert(size > 0),
      assert(value == null || (value >= 0 && value <= 1));

  const CdlProLoader.compact({Key? key, double size = 24, double? value})
    : this(key: key, size: size, value: value);

  final double size;
  final double? value;

  // No chunk event is sent while waiting for the first network response.
  static Widget imageFrame(
    BuildContext context,
    Widget child,
    int? frame,
    bool synchronous,
  ) {
    if (synchronous || frame != null) return child;
    return const Center(child: CdlProLoader(size: 64));
  }

  static Widget imageBuilder(
    BuildContext context,
    Widget child,
    ImageChunkEvent? event,
  ) {
    if (event == null) return child;
    final bytes = event.expectedTotalBytes;
    final fraction =
        bytes == null || bytes <= 0
            ? null
            : (event.cumulativeBytesLoaded / bytes).clamp(0.0, 1.0);
    return Center(child: CdlProLoader(size: 64, value: fraction));
  }

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final controller = useAnimationController(
      duration: const Duration(milliseconds: 1400),
    );
    final animate = value == null && !MediaQuery.disableAnimationsOf(context);
    useEffect(() {
      if (animate) {
        controller.repeat();
      } else {
        controller.reset();
      }
      return null;
    }, [animate]);

    final language = Localizations.localeOf(context).languageCode;
    final strings =
        CodegenLoader.mapLocales[language] ?? CodegenLoader.mapLocales['en']!;
    return Semantics(
      label: strings[LocaleKeys.loading] as String,
      value: value == null ? null : '${(value! * 100).round()}%',
      container: true,
      child: RepaintBoundary(
        child: SizedBox.square(
          dimension: size,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final side = constraints.biggest.shortestSide;
              return Center(
                child: CustomPaint(
                  size: Size.square(side),
                  painter: _LoaderPainter(controller, colors, value),
                  child:
                      side < 48
                          ? null
                          : SizedBox.square(
                            dimension: side,
                            child: Center(
                              child: FractionalTranslation(
                                translation: const Offset(0, -.1),
                                child: StudyIcon(
                                  AppLogos.truck,
                                  colors.accent,
                                  size: side * .54,
                                ),
                              ),
                            ),
                          ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}

class _LoaderPainter extends CustomPainter {
  _LoaderPainter(this.phase, this.colors, this.value) : super(repaint: phase);

  final Animation<double> phase;
  final StudyTheme colors;
  final double? value;

  @override
  void paint(Canvas canvas, Size size) {
    final side = size.shortestSide;
    if (side <= 0) return;
    final center = size.center(Offset.zero);
    final compact = side < 48;
    final width = compact ? side * .115 : side * .044;
    final ring = Rect.fromCircle(center: center, radius: (side - width) / 2);
    final brush =
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = width
          ..color = colors.outline;
    canvas.drawOval(ring, brush);

    const turn = math.pi * 2;
    final t = phase.value;
    final sweep = value ?? (.34 + .18 * (1 - math.cos(turn * t)));
    canvas.save();
    canvas
      ..translate(center.dx, center.dy)
      ..rotate(turn * t)
      ..translate(-center.dx, -center.dy);
    brush.shader = StudyTheme.action.createShader(ring);
    canvas.drawArc(ring, -math.pi / 2, turn * sweep, false, brush);
    canvas.restore();
    if (compact) return;

    canvas.drawCircle(
      center,
      side * .415,
      Paint()..shader = colors.hero.createShader(ring),
    );
    final road = Rect.fromLTWH(side * .27, side * .695, side * .46, side * .03);
    canvas.save();
    canvas.clipRect(road);
    brush.strokeWidth = road.height;
    for (var i = 0; i < 4; i++) {
      final x = road.left + (i - t) * road.width / 3;
      canvas.drawLine(
        Offset(x, road.center.dy),
        Offset(x + road.width * .18, road.center.dy),
        brush,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LoaderPainter old) =>
      old.phase != phase || old.colors != colors || old.value != value;
}
