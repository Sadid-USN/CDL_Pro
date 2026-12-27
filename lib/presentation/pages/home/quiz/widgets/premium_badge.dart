import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_svg/flutter_svg.dart';

class PremiumBadge extends HookWidget {
  const PremiumBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final reduced = MediaQuery.disableAnimationsOf(context);
    final shine = useAnimationController(
      duration: const Duration(milliseconds: 2800),
    );
    useEffect(() {
      if (reduced) {
        shine.stop();
      } else {
        shine.repeat();
      }
      return null;
    }, [shine, reduced]);

    final medal = SvgPicture.asset(
      AppLogos.premiumBadge,
      width: 68,
      height: 79,
      excludeFromSemantics: true,
    );
    if (reduced) return medal;
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: shine,
        child: medal,
        builder:
            (_, child) => ShaderMask(
              blendMode: BlendMode.srcATop,
              shaderCallback: (rect) {
                final x = -2.2 + 4.4 * shine.value;
                return LinearGradient(
                  begin: Alignment(x - .62, -.18),
                  end: Alignment(x + .62, .18),
                  colors: const [
                    Color(0x00FFCB74),
                    Color(0x66FFCD61),
                    Color(0xCFFFF7BF),
                    Color(0x33FFD364),
                    Color(0x00FFCB74),
                  ],
                  stops: const [0, .36, .49, .63, 1],
                ).createShader(rect);
              },
              child: child,
            ),
      ),
    );
  }
}
