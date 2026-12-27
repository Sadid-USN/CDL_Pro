import 'package:cdl_pro/core/utils/quiz_feedback.dart';
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'reset_buttn.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/cdl_tests_bloc/cdl_tests.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class NextBackButtons extends StatelessWidget {
  final QuizLoadedState state;

  const NextBackButtons({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final bloc = context.read<CDLTestsBloc>();
    final pending = state.pendingOption;
    final confirmed = state.confirmedOption != null;
    final enabled = confirmed || pending != null;
    final colors = StudyTheme.of(context);
    return BlocListener<CDLTestsBloc, AbstractCDLTestsState>(
      listenWhen:
          (previous, current) =>
              previous is QuizLoadedState &&
              current is QuizLoadedState &&
              previous.pendingOption != null &&
              previous.confirmedOption == null &&
              current.confirmedOption == previous.pendingOption &&
              identical(previous.question, current.question),
      listener: (context, current) {
        if (ModalRoute.of(context)?.isCurrent == false) return;
        final answer = current as QuizLoadedState;
        QuizFeedback.answer(
          correct: answer.confirmedOption == answer.question.correctOption,
        );
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!confirmed) ...[
            Text(
              context.tr(LocaleKeys.changeBeforeConfirm),
              style: TextStyle(
                inherit: false,
                color: colors.muted,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 10),
          ],
          Row(
            children: [
              const ResetButton(),
              const SizedBox(width: 10),
              Expanded(
                child: StudyPrimaryButton(
                  enableHaptics: confirmed && !state.canFinish,
                  title: context.tr(
                    !confirmed
                        ? LocaleKeys.confirmAnswer
                        : state.canFinish
                        ? LocaleKeys.completeTheTest
                        : LocaleKeys.nextQuestion,
                  ),
                  trailing: StudyIcon(
                    AppLogos.arrowRight,
                    enabled ? StudyTheme.buttonText : colors.muted,
                    size: 22,
                  ),
                  onTap:
                      !enabled
                          ? null
                          : () {
                            if (!confirmed) {
                              bloc.add(
                                AnswerQuestionEvent(
                                  state.question.question,
                                  pending!,
                                ),
                              );
                            } else {
                              bloc.add(const NextQuestionsEvent());
                            }
                          },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
