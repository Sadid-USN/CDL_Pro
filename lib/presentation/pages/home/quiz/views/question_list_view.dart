import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:auto_route/auto_route.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/domain/models/quiz_block.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/profile_bloc/profile.dart';
import 'package:cdl_pro/presentation/blocs/purchase/purchase.dart';
import 'package:cdl_pro/presentation/blocs/question_list_cubit.dart';
import 'package:cdl_pro/router/routes.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';

import '../category_labels.dart';
import '../widgets/catalog_header.dart';
import '../widgets/question_grid.dart';

class QuestionListView extends StatelessWidget {
  const QuestionListView({
    super.key,
    required this.block,
    required this.category,
    required this.title,
    required this.model,
    required this.onBack,
  });
  final QuizBlock block;
  final String category, title;
  final TestsDataModel model;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final user = context.select((ProfileBloc bloc) => bloc.state.user);
    final uid = user == null || user.isAnonymous ? null : user.uid;
    final language = context.locale.languageCode;
    final number = block.number;
    return SafeArea(
      bottom: false,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 650),
          child: Column(
            children: [
              CatalogHeader(
                title:
                    number == null
                        ? context.tr(LocaleKeys.allQuestions)
                        : context.tr(
                          LocaleKeys.questionBlock,
                          args: [number.toString().padLeft(2, '0')],
                        ),
                onBack: onBack,
              ),
              Expanded(
                child: BlocProvider(
                  key: ValueKey((uid, language, block)),
                  create:
                      (_) => QuestionListCubit.forAccount(
                        block,
                        GetIt.I<QuizProgressRepository>(),
                        (
                          uid: uid,
                          language: language,
                          category: category,
                          quizId: legacyQuizId(block.questions, category),
                        ),
                      ),
                  child: BlocListener<CDLTestsBloc, AbstractCDLTestsState>(
                    listener: (context, state) {
                      if (context.read<CDLTestsBloc>().isCurrentAttempt(uid)) {
                        context.read<QuestionListCubit>().onQuizState(state);
                      }
                    },
                    child: BlocBuilder<QuestionListCubit, QuestionListState>(
                      builder:
                          (context, state) => switch (state) {
                            QuestionsLoading() => const Center(
                              child: CdlProLoader(),
                            ),
                            QuestionsFailed() => Center(
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      context.tr(
                                        LocaleKeys.progressUnavailable,
                                      ),
                                      style: TextStyle(
                                        inherit: false,
                                        color: StudyTheme.of(context).text,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    StudyPrimaryButton(
                                      title: context.tr(
                                        LocaleKeys.catalogRetry,
                                      ),
                                      onTap:
                                          context
                                              .read<QuestionListCubit>()
                                              .refresh,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            QuestionsReady() => QuestionGrid(
                              block: block,
                              title: englishCategoryTitle(category),
                              progress: state,
                              onOpen: (index) => _open(context, index),
                            ),
                          },
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _open(BuildContext context, int index) async {
    if (block.requiresPremium &&
        !context.read<PurchaseBloc>().state.isPremium) {
      return;
    }
    await context.router.push(
      QuizRoute(
        chapterTitle: title,
        questions: block.questions,
        startIndex: block.start,
        initialQuestionId: block.questions[index].id,
        categoryKey: category,
        model: model,
      ),
    );
  }
}
