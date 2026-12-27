import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_card.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:cdl_pro/generated/codegen_loader.g.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import '../category_labels.dart';

class TestCategoryCard extends StatelessWidget {
  const TestCategoryCard({
    super.key,
    required this.category,
    required this.chapter,
    required this.narrow,
    required this.reserveAvailability,
    required this.onTap,
  });
  final bool narrow, reserveAvailability;
  final String category;
  final TestChapter chapter;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final (label, icon) = categoryLabels[category]!;
    final title = context.tr(label);
    final english = CodegenLoader.mapLocales['en']![label] as String;
    final secondary = TextStyle(
      inherit: false,
      color: colors.muted,
      fontSize: 12,
    );
    return StudyCard(
      layout: StudyCardLayout.tile,
      compact: narrow,
      title: title,
      subtitle: english == title ? null : english,
      icon: icon,
      onTap: onTap,
      footer: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (reserveAvailability) ...[
            const SizedBox(height: 5),
            Visibility(
              maintainSize: true,
              maintainState: true,
              maintainAnimation: true,
              visible: chapter.questions.length != chapter.total,
              child: Text(
                context.tr(
                  LocaleKeys.catalogAvailable,
                  args: ['${chapter.questions.length}'],
                ),
                style: secondary,
              ),
            ),
          ],
          if (reserveAvailability) const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.end,
              spacing: 4,
              runSpacing: 6,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr(LocaleKeys.catalogTotal), style: secondary),
                    Text(
                      '${chapter.total}',
                      style: TextStyle(
                        inherit: false,
                        color: colors.text,
                        fontSize: narrow ? 20 : 22,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 7,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: colors.success.withValues(alpha: .12),
                    border: Border.all(
                      color: colors.success.withValues(alpha: .24),
                    ),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Text(
                    context.tr(
                      LocaleKeys.catalogFree,
                      args: ['${chapter.freeLimit}'],
                    ),
                    style: TextStyle(
                      inherit: false,
                      color: colors.success,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
