import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:auto_route/auto_route.dart';
import 'package:cdl_pro/core/core.dart';
import 'package:cdl_pro/core/utils/utils.dart';
import 'package:cdl_pro/domain/models/models.dart';
import 'package:cdl_pro/domain/models/quiz_score.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:cdl_pro/presentation/blocs/settings_bloc/settings_bloc.dart';
import 'package:cdl_pro/presentation/pages/home/quiz/widgets/widgets.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';

@RoutePage()
class QuizPage extends HookWidget {
  final String? initialQuestionId;
  final String chapterTitle;
  final List<Question> questions;
  final int startIndex;
  final String categoryKey;
  final TestsDataModel model;

  const QuizPage({
    super.key,
    this.initialQuestionId,
    required this.chapterTitle,
    required this.questions,
    required this.startIndex,
    required this.categoryKey,
    required this.model,
  });

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CDLTestsBloc>();

    useEffect(() {
      bloc.add(
        LoadQuizEvent(
          questions,
          initialQuestionId: initialQuestionId,
          initialLanguage: context.read<SettingsBloc>().currentLangCode,
          subcategory: categoryKey,
        ),
      );

      return null;
    }, [bloc, categoryKey, questions, initialQuestionId]);

    return _QuizPageContent(
      model: model,
      categoryKey: categoryKey,
      chapterTitle: chapterTitle,
      questions: questions,
      startIndex: startIndex,
    );
  }
}

class _QuizPageContent extends StatelessWidget {
  final String chapterTitle;
  final List<Question> questions;
  final int startIndex;
  final String categoryKey;
  final TestsDataModel model;

  const _QuizPageContent({
    required this.chapterTitle,
    required this.questions,
    required this.startIndex,
    required this.categoryKey,
    required this.model,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CDLTestsBloc, AbstractCDLTestsState>(
      builder: (context, state) {
        return OrientationBuilder(
          builder: (context, orientation) {
            return PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, result) async {
                if (!didPop) {
                  // только Для Android показываем диалог при нажатии системной кнопки

                  ExitConfirmationDialog.showAndHandle(context);
                }
              },
              child: Scaffold(
                appBar: AppBar(
                  //
                  title: _buildAppBarTitle(state),
                  leading: IconButton(
                    icon: const Icon(Icons.arrow_back_ios),
                    onPressed:
                        () => ExitConfirmationDialog.showAndHandle(context),
                  ),
                  actions: [const ResetButton()],
                ),
                body: _buildBody(state),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildAppBarTitle(AbstractCDLTestsState state) {
    final cardNumber = ((startIndex - 1) ~/ questions.length) + 1;

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          Text(chapterTitle, style: AppTextStyles.merriweatherBold14),
          Text(
            ' #$cardNumber',
            style: AppTextStyles.robotoMonoBold14.copyWith(),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(AbstractCDLTestsState state) {
    if (state is QuizLoadedState) {
      return SingleQuestionView(
        model: model,
        key: ValueKey(state.currentPage),
        state: state,
        chapterTitle: chapterTitle,
        questions: questions,
        startIndex: startIndex,
        categoryKey: categoryKey,
      );
    }
    return const Center(child: CdlProLoader());
  }

  // void _goToProfilePage(BuildContext context) {
  //   navigateToPage(
  //     context,
  //     route: const ProfileRoute(), // ← свой auto_route к профилю
  //     clearStack: true,
  //   );
  // }
}

class SingleQuestionView extends StatelessWidget {
  final TestsDataModel model;
  final QuizLoadedState state;
  final String chapterTitle;
  final List<Question> questions;
  final int startIndex;
  final String categoryKey;

  const SingleQuestionView({
    super.key,
    required this.model,
    required this.state,
    required this.chapterTitle,
    required this.questions,
    required this.startIndex,
    required this.categoryKey,
  });

  @override
  Widget build(BuildContext context) {
    if (state.allQuestions.isEmpty ||
        state.currentPage >= state.allQuestions.length) {
      return const Center(child: CdlProLoader());
    }
    final currentQuestion = state.allQuestions[state.currentPage];
    final questionNumber = state.currentPage + 1;
    final userAnswer = state.userAnswers[currentQuestion.question];
    final isAnswered = userAnswer != null;
    final isCorrect = isAnswered && userAnswer == currentQuestion.correctOption;

    return Column(
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: QuestionCard(
              question: currentQuestion,
              questionNumber: questionNumber,
              isAnswered: isAnswered,
              userAnswer: userAnswer,
              isCorrect: isCorrect,
              allQuestions: state.allQuestions,
              userAnswers: state.userAnswers,
            ),
          ),
        ),
        NextBackButtons(
          isFirstQuestion: state.currentPage == 0,
          isLastQuestion: state.canFinish,
          isAnswered: isAnswered,
          chapterTitle: chapterTitle,
          categoryKey: categoryKey,
          model: model,
          allQuestions: state.allQuestions,
          userAnswers: state.userAnswers,
        ),
      ],
    );
  }
}

class QuestionCard extends StatelessWidget {
  final Question question;
  final int questionNumber;
  final bool isAnswered;
  final String? userAnswer;
  final bool isCorrect;
  final List<Question> allQuestions;
  final Map<String, String> userAnswers;

  const QuestionCard({
    super.key,
    required this.question,
    required this.questionNumber,
    required this.isAnswered,
    required this.userAnswer,
    required this.isCorrect,
    required this.allQuestions,
    required this.userAnswers,
  });

  @override
  Widget build(BuildContext context) {
    final score = QuizScore(allQuestions, userAnswers);
    final correctCount = score.correct;
    final incorrectCount = score.mistakes.length;

    return BlocBuilder<CDLTestsBloc, AbstractCDLTestsState>(
      builder: (context, state) {
        return Padding(
          padding: EdgeInsets.all(12.r),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [],
              ),
              const SizedBox(height: 8),

              ProgressBar(
                questionNumber: questionNumber,
                allQuestions: allQuestions.length,
                incorrectCount: incorrectCount,
                correctCount: correctCount,
              ),
              AuthReminderBanner(),

              SizedBox(height: 8.h),
              Text(
                question.question,
                style: AppTextStyles.merriweather16.copyWith(
                  color: AppColors.softBlack,
                ),
              ),
              SizedBox(height: 16.h),
              ...QuestionOptions.buildOptions(
                context,
                question,
                isAnswered,
                userAnswer,
                isCorrect,
              ),
              if (isAnswered) ...[
                const SizedBox(height: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.start,
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        SvgPicture.asset(
                          AppLogos.explanation,
                          height: 30.h,
                          colorFilter: ColorFilter.mode(
                            AppColors.lightPrimary,
                            BlendMode.srcIn,
                          ),
                        ),
                        Text(
                          LocaleKeys.explanation.tr(),
                          style: AppTextStyles.merriweatherBold14.copyWith(
                            color:
                                Theme.of(context).textTheme.titleMedium?.color,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    Padding(
                      padding: EdgeInsets.only(left: 32.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            question.description,
                            style: AppTextStyles.inter14,
                          ),
                          SizedBox(height: 12.h),
                          if (question.images?.isNotEmpty ?? false)
                            GalleryButton(images: question.images),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class QuestionOptions extends StatelessWidget {
  final Question question;
  final bool isAnswered;
  final String? userAnswer;
  final bool isCorrect;

  const QuestionOptions({
    super.key,
    required this.question,
    required this.isAnswered,
    required this.userAnswer,
    required this.isCorrect,
  });

  static List<Widget> buildOptions(
    BuildContext context,
    Question question,
    bool isAnswered,
    String? userAnswer,
    bool isCorrect,
  ) {
    final sortedEntries =
        question.options.entries.toList()
          ..sort((a, b) => a.key.compareTo(b.key)); // Сортируем по A,B,C,D

    return sortedEntries.map((entry) {
      final optionKey = entry.key;
      final optionText = entry.value;
      final isSelected = userAnswer == optionKey;
      final isCorrectOption = optionKey == question.correctOption;

      Color backgroundColor = Colors.white;
      Color? iconColor;

      if (isAnswered) {
        if (isCorrectOption) {
          backgroundColor = AppColors.greenSoft;
          iconColor = AppColors.simpleGreen;
        } else if (isSelected) {
          backgroundColor = AppColors.errorColor.withValues(alpha: 0.4);
          iconColor = AppColors.errorColor;
        }
      }

      return InkWell(
        borderRadius: BorderRadius.circular(30.r),
        onTap:
            !isAnswered
                ? () => context.read<CDLTestsBloc>().add(
                  AnswerQuestionEvent(question.question, optionKey),
                )
                : null,
        child: Container(
          margin: EdgeInsets.only(bottom: 8.h),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(30.r),
          ),
          padding: const EdgeInsets.all(12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text(
                '$optionKey •',
                style: AppTextStyles.merriweatherBold16.copyWith(
                  color: AppColors.darkBackground,
                ),
              ),
              SizedBox(width: 7.w),
              Expanded(
                child: Text(
                  optionText,
                  style: AppTextStyles.merriweather12.copyWith(
                    color: AppColors.darkBackground,
                  ),
                ),
              ),
              if (isAnswered && (isSelected || isCorrectOption))
                SvgPicture.asset(
                  isCorrectOption ? AppLogos.correct : AppLogos.wrong,
                  height: 16.h,
                  colorFilter:
                      iconColor != null
                          ? ColorFilter.mode(iconColor, BlendMode.srcIn)
                          : null,
                ),
            ],
          ),
        ),
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: buildOptions(
        context,
        question,
        isAnswered,
        userAnswer,
        isCorrect,
      ),
    );
  }
}
