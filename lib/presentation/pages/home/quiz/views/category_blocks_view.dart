import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/presentation/blocs/test_catalog_cubit.dart';
import 'package:cdl_pro/core/extensions/chapters_extentions.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/purchase/purchase.dart';
import 'question_list_view.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import '../widgets/catalog_header.dart';
import '../widgets/premium_bottom_sheet.dart';
import '../widgets/quiz_block_card.dart';
import '../category_labels.dart';

class CategoryBlocksView extends HookWidget {
  const CategoryBlocksView({
    super.key,
    required this.categoryKey,
    required this.model,
    required this.onBack,
  });
  final String? categoryKey;
  final TestsDataModel? model;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final category = categoryKey;
    final catalog = model;
    final chapter = catalog?.chapters.toMap()[category];
    final label = categoryLabels[category]?.$1;
    final purchases = context.read<PurchaseBloc>();
    useEffect(() {
      if (chapter != null) purchases.add(CheckPastPurchases());
      return null;
    }, [category, purchases]);
    final blocks = useMemoized(
      () => chapter == null ? <QuizBlock>[] : QuizBlock.forChapter(chapter),
      [chapter],
    );
    if (category == null ||
        catalog == null ||
        label == null ||
        blocks.isEmpty) {
      return SafeArea(
        child: CatalogHeader(
          title: context.tr(LocaleKeys.catalogEmpty),
          onBack: onBack,
        ),
      );
    }
    final title = context.tr(label);
    final nav = context.watch<CatalogNavigation>();
    void open(int index) {
      final block = blocks[index];
      if (block.requiresPremium && !purchases.state.isPremium) {
        if (purchases.state is PremiumLoading) return;
        showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          builder: (_) => PremiumBottomSheet(),
        );
        return;
      }
      nav.selectBlock(index);
    }

    final state = context.watch<PurchaseBloc>().state;
    final checking = state is PremiumLoading;
    final selected = nav.state?.block;
    if (selected != null && selected >= 0 && selected < blocks.length) {
      final block = blocks[selected];
      if (!block.requiresPremium || state.isPremium) {
        return QuestionListView(
          block: block,
          category: category,
          title: title,
          model: catalog,
          onBack: nav.back,
        );
      }
    }
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: Column(
            children: [
              CatalogHeader(title: title, onBack: onBack),
              Expanded(
                child: ListView.separated(
                  key: PageStorageKey('blocks-$category'),
                  primary: false,
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
                  itemCount: blocks.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    if (index == 0) {
                      return Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${context.tr(LocaleKeys.questionBlocks)} · ${blocks.length - 1}',
                              style: TextStyle(
                                inherit: false,
                                color: colors.muted,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (checking) const CdlProLoader.compact(size: 18),
                        ],
                      );
                    }
                    final block = blocks[index - 1];
                    final locked = block.requiresPremium && !state.isPremium;
                    return QuizBlockCard(
                      block: block,
                      category: category,
                      locked: locked,
                      onTap: locked && checking ? null : () => open(index - 1),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
