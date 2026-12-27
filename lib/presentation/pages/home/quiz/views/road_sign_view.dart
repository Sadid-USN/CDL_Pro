import 'package:cdl_pro/core/utils/quiz_feedback.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/data/impl/study_catalog_repository.dart';
import 'package:cdl_pro/domain/models/road_sign_model.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:cdl_pro/presentation/blocs/road_sign_bloc/road_sign.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import '../widgets/catalog_header.dart';
import '../widgets/road_sign_catalog.dart';
import '../widgets/road_sign_quiz_card.dart';

class RoadSignView extends HookWidget {
  const RoadSignView({super.key, required this.source, required this.onBack});
  final Stream<QuerySnapshot>? source;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final retry = useState(0);
    final stream = useMemoized(
      () => source == null ? null : StudyCatalogRepository.signsFrom(source!),
      [source, retry.value],
    );
    final snapshot = useStream(stream, preserveState: false);
    final data = snapshot.data;
    if (data == null || data.signs.isEmpty) {
      return Column(
        children: [
          CatalogHeader(
            title: context.tr(LocaleKeys.roadSigns),
            onBack: onBack,
          ),
          Expanded(
            child: Center(
              child:
                  snapshot.hasError || data != null
                      ? SingleChildScrollView(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Text(
                              context.tr(
                                snapshot.hasError
                                    ? LocaleKeys.signsError
                                    : LocaleKeys.noSigns,
                              ),
                              style: TextStyle(
                                color: StudyTheme.of(context).text,
                              ),
                            ),
                            const SizedBox(height: 16),
                            StudyOutlineButton(
                              title: context.tr(LocaleKeys.catalogRetry),
                              onTap: () => retry.value++,
                            ),
                          ],
                        ),
                      )
                      : const CdlProLoader(),
            ),
          ),
        ],
      );
    }
    return RoadSignContent(
      signs: data.signs,
      cached: data.cached,
      onBack: onBack,
    );
  }
}

class RoadSignContent extends HookWidget {
  const RoadSignContent({
    super.key,
    required this.signs,
    required this.cached,
    required this.onBack,
  });
  final List<RoadSignModel> signs;
  final bool cached;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final bloc = context.watch<RoadSignBloc>();
    useEffect(() {
      bloc.add(LoadRoadSignsEvent(signs));
      return null;
    }, [bloc, signs]);
    useEffect(() {
      bloc.add(LoadSavedAnswersEvent());
      return null;
    }, [bloc]);
    final state = bloc.state;
    final language = context.locale.languageCode;
    final search = useTextEditingController();
    final query = useListenable(search).text.trim().toLowerCase();
    final detail = useState<String?>(null);
    final colors = StudyTheme.of(context);
    if (state.signs.isEmpty) return const Center(child: CdlProLoader());
    final filtered =
        state.signs.where((s) {
          final name = s.quiz[language]?.signName ?? '';
          return query.isEmpty ||
              name.toLowerCase().contains(query) ||
              (s.quiz['en']?.signName.toLowerCase().contains(query) ?? false);
        }).toList();
    final index = filtered.indexWhere((sign) => sign.id == detail.value);
    final mode =
        state.isQuizMode
            ? RoadSignScreenMode.quiz
            : index < 0
            ? RoadSignScreenMode.list
            : RoadSignScreenMode.detail;
    void back() {
      switch (mode) {
        case RoadSignScreenMode.list:
          onBack();
        case RoadSignScreenMode.detail:
          detail.value = null;
        case RoadSignScreenMode.quiz:
          bloc.add(const ToggleModeEvent(false));
      }
    }

    Widget quiz() {
      final sign = state.signs[state.currentIndex];
      final question = sign.quiz[language];
      if (question == null) {
        return Center(child: Text(context.tr(LocaleKeys.signsError)));
      }
      final answer = sign.displayLetter(state.userAnswers[sign.id]?[language]);
      return BlocListener<RoadSignBloc, RoadSignState>(
        listenWhen:
            (a, b) =>
                a.pending != null &&
                a.userAnswers[sign.id]?[language] == null &&
                b.userAnswers[sign.id]?[language] != null,
        listener:
            (context, next) => QuizFeedback.answer(
              correct:
                  sign.displayLetter(next.userAnswers[sign.id]?[language]) ==
                  question.correctAnswer,
            ),
        child: RoadSignQuizCard(
          key: ValueKey(sign.id),
          onPressed: () {
            bloc.add(ResetQuizEvent());
          },
          state: state,
          sign: sign,
          quiz: question,
          userAnswer: answer,
          isAnswered: answer != null,
          language: language,
        ),
      );
    }

    return PopScope<void>(
      canPop: mode == RoadSignScreenMode.list,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) back();
      },
      child: Column(
        children: [
          CatalogHeader(title: context.tr(LocaleKeys.roadSigns), onBack: back),
          if (cached)
            Text(
              context.tr(LocaleKeys.catalogCached),
              style: TextStyle(color: colors.muted),
            ),
          Expanded(
            child: switch (mode) {
              RoadSignScreenMode.quiz => quiz(),
              RoadSignScreenMode.detail => RoadSignDetail(
                sign: filtered[index],
                onNext:
                    index + 1 < filtered.length
                        ? () => detail.value = filtered[index + 1].id
                        : null,
                onBack: back,
              ),
              RoadSignScreenMode.list => RoadSignCatalog(
                signs: filtered,
                search: search,
                answers: state.userAnswers,
                onSelect: (id) {
                  FocusScope.of(context).unfocus();
                  detail.value = id;
                },
                onPractice: () {
                  FocusScope.of(context).unfocus();
                  bloc.add(const ToggleModeEvent(true));
                },
              ),
            },
          ),
        ],
      ),
    );
  }
}
