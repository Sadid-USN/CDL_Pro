import 'package:cdl_pro/presentation/blocs/chapter_progress_cubit.dart';
import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:get_it/get_it.dart';
import '../widgets/chapter_list.dart';
import 'package:cdl_pro/presentation/blocs/test_catalog_cubit.dart';
import 'package:cdl_pro/core/extensions/chapters_extentions.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/purchase/purchase.dart';
import 'question_list_view.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import '../widgets/catalog_header.dart';
import '../widgets/premium_bottom_sheet.dart';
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
        PremiumBottomSheet.show(context, category: title);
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
    final user = context.select((ProfileBloc bloc) => bloc.state.user);
    final uid = user == null || user.isAnonymous ? null : user.uid;
    final language = context.locale.languageCode;
    return BlocProvider(
      key: ValueKey((uid, language, category, blocks)),
      create:
          (_) => ChapterProgressCubit(
            blocks: blocks,
            category: category,
            language: language,
            uid: uid,
            repository: GetIt.I<QuizProgressRepository>(),
          ),
      child: ChapterList(
        title: title,
        category: category,
        blocks: blocks,
        premium: state.isPremium,
        checking: checking,
        onBack: onBack,
        onOpen: open,
      ),
    );
  }
}
