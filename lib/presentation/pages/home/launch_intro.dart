import 'dart:math' as math;
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'truck_scene.dart';

class LaunchIntro extends HookWidget {
  const LaunchIntro({super.key, required this.child});
  final Widget child;

  static bool completeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_LaunchStatus>()?.complete ??
      true;

  @override
  Widget build(BuildContext context) {
    final controller = useAnimationController(
      duration: const Duration(milliseconds: 2100),
    );
    final reduced = MediaQuery.disableAnimationsOf(context);
    final done = useState(reduced);
    useEffect(() {
      if (reduced) {
        done.value = true;
        controller.stop();
      } else if (!done.value) {
        controller.forward().then((_) {
          if (context.mounted) done.value = true;
        });
      }
      return null;
    }, [reduced]);
    const colors = StudyTheme.dark;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _LaunchStatus(
            complete: done.value,
            child: ExcludeSemantics(excluding: !done.value, child: child),
          ),
          if (!done.value)
            FadeTransition(
              opacity: controller
                  .drive(CurveTween(curve: const Interval(.91, 1)))
                  .drive(Tween(begin: 1.0, end: 0.0)),
              child: AbsorbPointer(
                child: ColoredBox(
                  color: colors.background,
                  child: FadeTransition(
                    opacity: controller
                        .drive(CurveTween(curve: const Interval(.81, .91)))
                        .drive(Tween(begin: 1.0, end: 0.0)),
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final width = math.min(
                          560.0,
                          math.min(box.maxWidth, box.maxHeight * .93),
                        );
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: width,
                              height: width * .88,
                              child: TruckScene(animation: controller),
                            ),
                            Positioned(
                              top: box.maxHeight / 2 + width * .305,
                              child: FadeTransition(
                                opacity: controller.drive(
                                  CurveTween(curve: const Interval(.26, .54)),
                                ),
                                child: Text.rich(
                                  TextSpan(
                                    text: 'CDL ',
                                    children: [
                                      TextSpan(
                                        text: 'PRO',
                                        style: TextStyle(color: colors.accent),
                                      ),
                                    ],
                                  ),
                                  textScaler: TextScaler.noScaling,
                                  style: TextStyle(
                                    inherit: false,
                                    fontFamily: 'Roboto',
                                    color: colors.text,
                                    fontSize: width * .091,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// Let navigation finish underneath the splash. Only the home card shine waits.
class _LaunchStatus extends InheritedWidget {
  const _LaunchStatus({required this.complete, required super.child});
  final bool complete;

  @override
  bool updateShouldNotify(_LaunchStatus oldWidget) =>
      complete != oldWidget.complete;
}
