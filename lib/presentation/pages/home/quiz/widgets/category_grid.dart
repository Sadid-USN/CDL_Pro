import 'package:cdl_pro/core/extensions/chapters_extentions.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'test_category_card.dart';

class CategoryGrid extends HookWidget {
  const CategoryGrid({
    super.key,
    required this.model,
    required this.onCategory,
  });
  final TestsDataModel model;
  final void Function(String, TestsDataModel) onCategory;

  @override
  Widget build(BuildContext context) {
    final chapters = model.chapters.toMap().entries.toList(growable: false);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final controller = useAnimationController(
      duration: const Duration(milliseconds: 360),
    );
    useEffect(() {
      if (reduceMotion) {
        controller.value = 1;
      } else {
        controller.forward();
      }
      return null;
    }, [reduceMotion]);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return LayoutBuilder(
      builder: (context, box) {
        const gap = 10.0;
        final width = (box.maxWidth - gap) / 2;
        final columns = width >= 137 * scale ? 2 : 1;
        final compact = columns == 2 && width < 166 * scale;
        final rows = <Widget>[];
        for (int i = 0; i < chapters.length; i += columns) {
          final entries = chapters.skip(i).take(columns);
          final reserve = entries.any(
            (entry) => entry.value.questions.length != entry.value.total,
          );
          final row = ConstrainedBox(
            constraints: BoxConstraints(
              minHeight:
                  columns == 1
                      ? 0
                      : compact
                      ? 143
                      : 170,
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: gap,
                children: [
                  for (final item in entries)
                    Expanded(
                      child: TestCategoryCard(
                        key: ValueKey(item.key),
                        category: item.key,
                        chapter: item.value,
                        narrow: compact,
                        reserveAvailability: reserve,
                        onTap: () => onCategory(item.key, model),
                      ),
                    ),
                ],
              ),
            ),
          );
          final start = .32 * i / chapters.length;
          final reveal = controller.drive(
            CurveTween(
              curve: Interval(start, start + .68, curve: Curves.easeOutCubic),
            ),
          );
          rows.add(
            reduceMotion
                ? row
                : FadeTransition(
                  opacity: reveal,
                  child: SlideTransition(
                    position: reveal.drive(
                      Tween(begin: const Offset(0, .075), end: Offset.zero),
                    ),
                    child: row,
                  ),
                ),
          );
        }
        return Column(spacing: gap, children: rows);
      },
    );
  }
}
