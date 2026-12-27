import 'package:auto_route/auto_route.dart';
import 'package:cdl_pro/core/extensions/chapters_extentions.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/core/utils/show_confirmation_dialog.dart';
import 'package:cdl_pro/domain/models/models.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:cdl_pro/presentation/blocs/settings_bloc/settings_bloc.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:cdl_pro/presentation/blocs/purchase/purchase.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'widgets/quiz_content.dart';
import 'widgets/quiz_outcome.dart';
import 'package:cdl_pro/core/utils/quiz_feedback.dart';
import 'widgets/next_back_buttons.dart';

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
    final chapter = model.chapters.toMap()[categoryKey];
    final size = chapter?.freeLimit ?? 0;
    final freeIds =
        chapter?.questions.values.take(size).map((q) => q.id).toSet();
    final paid =
        freeIds == null || questions.any((q) => !freeIds.contains(q.id));
    final allowed =
        !paid || context.select((PurchaseBloc b) => b.state.isPremium);
    useEffect(() {
      if (!allowed) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (context.mounted &&
              !context.read<PurchaseBloc>().state.isPremium) {
            context.router.pop();
          }
        });
      }
      return null;
    }, [allowed]);

    useEffect(() {
      if (!allowed) return null;
      bloc.add(
        LoadQuizEvent(
          questions,
          initialQuestionId: initialQuestionId,
          initialLanguage: context.read<SettingsBloc>().currentLangCode,
          subcategory: categoryKey,
        ),
      );

      return () {
        if (!bloc.isClosed) {
          bloc.add(const SaveQuizProgressEvent());
          bloc.add(StopTimerEvent());
        }
      };
    }, [bloc, categoryKey, questions, initialQuestionId, allowed]);

    final lifecycle = useAppLifecycleState();
    useEffect(() {
      if (lifecycle == AppLifecycleState.paused && !bloc.isClosed) {
        bloc.add(const SaveQuizProgressEvent());
      }
      return null;
    }, [bloc, lifecycle]);
    if (!allowed) return const SizedBox.shrink();
    final label =
        startIndex == 0
            ? context.tr(LocaleKeys.workOnMistakes)
            : chapter?.questions.length == questions.length || size == 0
            ? context.tr(LocaleKeys.allQuestions)
            : context.tr(
              LocaleKeys.questionBlock,
              args: [
                (((startIndex - 1) ~/ size) + 1).toString().padLeft(2, '0'),
              ],
            );
    void exit() => ExitConfirmationDialog.showAndHandle(context);
    void close() => context.router.pop();
    void back() {
      final state = bloc.state;
      if (state is QuizLoadedState && state.view == QuizView.review) {
        bloc.add(
          ReviewMistakeEvent(
            state.mistakeIndex == 0 ? null : state.mistakeIndex - 1,
          ),
        );
      } else if (state is QuizLoadedState && state.quizCompleted) {
        close();
      } else {
        exit();
      }
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: Scaffold(
        backgroundColor: StudyTheme.of(context).background,
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 650),
              child: BlocConsumer<CDLTestsBloc, AbstractCDLTestsState>(
                listenWhen:
                    (previous, current) =>
                        previous is QuizLoadedState &&
                        !previous.quizCompleted &&
                        current is QuizLoadedState &&
                        current.view == QuizView.result,
                listener:
                    (context, state) => QuizFeedback.result(
                      passed: (state as QuizLoadedState).score.passed,
                    ),
                builder: (context, state) {
                  if (state is! QuizLoadedState || state.allQuestions.isEmpty) {
                    return const Center(child: CdlProLoader());
                  }
                  final section =
                      state.mistakePractice
                          ? context.tr(LocaleKeys.quizPracticeMistakes)
                          : label;
                  if (state.quizCompleted) {
                    return QuizOutcome(
                      state: state,
                      subtitle: '$chapterTitle · $section',
                      onClose: close,
                      onBack: back,
                      elapsed: bloc.elapsed,
                    );
                  }
                  return QuizContent(
                    title: chapterTitle,
                    blockLabel: section,
                    state: state,
                    onExit: exit,
                    actions: NextBackButtons(state: state),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}
