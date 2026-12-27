import 'dart:math' as math;

import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:rive/rive.dart' as rive;
import '../../main_tab.dart';

class RiveTabIcon extends HookWidget {
  const RiveTabIcon({
    super.key,
    required this.tab,
    required this.asset,
    required this.color,
  });

  final MainTab tab;
  final String asset;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final done = useState(false);
    if (done.value || !rive.RiveNative.isInitialized) {
      return StudyIcon(asset, color);
    }
    return SizedBox.square(
      dimension: 26,
      child: IgnorePointer(
        child: _TabMotion(
          tab: tab,
          color: color,
          onEnd: () {
            if (context.mounted) done.value = true;
          },
        ),
      ),
    );
  }
}

class _TabMotion extends HookWidget {
  const _TabMotion({
    required this.tab,
    required this.color,
    required this.onEnd,
  });
  final MainTab tab;
  final Color color;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final painter = useMemoized(() => _TabPainter(tab, onEnd), [tab]);
    useEffect(() => painter.dispose, [painter]);
    painter.stroke.color = color;
    return rive.RiveProceduralRenderingWidget(
      riveFactory: rive.Factory.flutter,
      painter: painter,
    );
  }
}

// Match the 64 × 64 viewBox of the tab SVGs so the resting frame stays aligned.
final class _TabPainter extends rive.ProceduralPainter {
  _TabPainter(this.tab, this.onEnd);
  final MainTab tab;
  final VoidCallback onEnd;
  final path = rive.Factory.flutter.makePath();
  final stroke =
      rive.Factory.flutter.makePaint()
        ..style = rive.PaintingStyle.stroke
        ..thickness = 3.1
        ..cap = StrokeCap.round
        ..join = StrokeJoin.round;
  double t = 0;

  @override
  bool advance(double elapsedSeconds) {
    if (t >= 1) return false;
    t = math.min(1.0, t + elapsedSeconds / 0.62);
    if (t == 1) {
      WidgetsBinding.instance.addPostFrameCallback((_) => onEnd());
    }
    return true;
  }

  @override
  void paint(rive.Renderer renderer, Size size, double paintPixelRatio) {
    final pulse = math.sin(math.pi * t);
    renderer
      ..save()
      ..scale(size.width / 64)
      ..translate(32, 32);
    path.reset();
    switch (tab) {
      case MainTab.home:
        renderer.scale(1 + 0.08 * pulse);
        renderer.translate(-32, -32);
        final lift = 6 * pulse;
        path
          ..moveTo(8, 30 - lift)
          ..lineTo(32, 10 - lift)
          ..lineTo(56, 30 - lift)
          ..moveTo(14, 27)
          ..lineTo(14, 55)
          ..lineTo(28, 55)
          ..lineTo(28, 40)
          ..lineTo(36, 40)
          ..lineTo(36, 55)
          ..lineTo(50, 55)
          ..lineTo(50, 27);
      case MainTab.tests:
        renderer.rotate(-0.14 * pulse);
        renderer.translate(-32, -32);
        path
          ..moveTo(19, 8)
          ..lineTo(45, 8)
          ..quadTo(51, 8, 51, 14)
          ..lineTo(51, 50)
          ..quadTo(51, 56, 45, 56)
          ..lineTo(19, 56)
          ..quadTo(13, 56, 13, 50)
          ..lineTo(13, 14)
          ..quadTo(13, 8, 19, 8)
          ..close()
          ..moveTo(21, 22)
          ..lineTo(43, 22)
          ..moveTo(21, 34)
          ..lineTo(34, 34)
          ..moveTo(21, 46)
          ..lineTo(43, 46);
        final down = const Interval(0.1, 0.32).transform(t);
        final up = const Interval(
          0.32,
          0.82,
          curve: Curves.easeOut,
        ).transform(t);
        path
          ..moveTo(38, 33)
          ..lineTo(38 + 4 * down, 33 + 4 * down);
        if (up > 0) path.lineTo(42 + 8 * up, 37 - 10 * up);
      case MainTab.settings:
        renderer.rotate(math.pi * (Curves.easeOutBack.transform(t) - 1));
        renderer.translate(-32, -32);
        path
          ..moveTo(27, 6)
          ..lineTo(37, 6)
          ..lineTo(39, 13)
          ..lineTo(45, 16)
          ..lineTo(52, 14)
          ..lineTo(57, 23)
          ..lineTo(52, 28)
          ..lineTo(52, 36)
          ..lineTo(57, 41)
          ..lineTo(52, 50)
          ..lineTo(45, 48)
          ..lineTo(39, 51)
          ..lineTo(37, 58)
          ..lineTo(27, 58)
          ..lineTo(25, 51)
          ..lineTo(19, 48)
          ..lineTo(12, 50)
          ..lineTo(7, 41)
          ..lineTo(12, 36)
          ..lineTo(12, 28)
          ..lineTo(7, 23)
          ..lineTo(12, 14)
          ..lineTo(19, 16)
          ..lineTo(25, 13)
          ..close()
          ..addOval(
            Rect.fromCircle(
              center: const Offset(32, 32),
              radius: 9 + pulse * 2,
            ),
          );
      case MainTab.profile:
        break;
    }
    renderer
      ..drawPath(path, stroke)
      ..restore();
  }

  @override
  void dispose() {
    path.dispose();
    stroke.dispose();
    super.dispose();
  }
}
