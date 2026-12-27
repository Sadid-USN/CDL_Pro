import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:flutter/widgets.dart';

class HomeCardShine extends StatelessWidget {
  const HomeCardShine({
    super.key,
    required this.animation,
    required this.index,
    required this.child,
    this.tint,
    this.radius,
  });
  final Animation<double> animation;
  final Color? tint;
  final BorderRadius? radius;
  final int index;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    return CustomPaint(
      foregroundPainter: _DoubleShine(
        animation,
        index,
        tint ?? StudyTheme.action.colors.first,
        radius ??
            colors.panel().borderRadius!.resolve(Directionality.of(context)),
      ),
      child: child,
    );
  }
}

class _DoubleShine extends CustomPainter {
  _DoubleShine(this.animation, this.index, this.tint, this.radius)
    : super(repaint: animation);
  final Animation<double> animation;
  final int index;
  final Color tint;
  final BorderRadius radius;

  @override
  void paint(Canvas canvas, Size size) {
    final start = 0.1 + index * 0.08;
    final t = Interval(
      start,
      start + 0.74,
      curve: Curves.easeInOutSine,
    ).transform(animation.value);
    if (t == 0 || t == 1) return;
    final bounds = Offset.zero & size;
    final width = size.width * 0.32;
    const slant = 0.34;
    final skew = size.height * slant;
    final band = Offset.zero & Size(width, size.height);
    final x = -width + (size.width + width + skew) * t;
    final clear = tint.withValues(alpha: 0);
    final gradient = LinearGradient(
      colors: [
        clear,
        tint.withValues(alpha: 0.18),
        clear,
        clear,
        tint.withValues(alpha: 0.28),
        clear,
      ],
      stops: const [0, 0.13, 0.26, 0.37, 0.66, 1],
    );
    canvas
      ..save()
      ..clipRRect(radius.toRRect(bounds))
      ..translate(x, 0)
      ..skew(-slant, 0)
      ..drawRect(band, Paint()..shader = gradient.createShader(band))
      ..restore();
  }

  @override
  bool? hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_DoubleShine old) =>
      animation != old.animation ||
      index != old.index ||
      tint != old.tint ||
      radius != old.radius;
}
