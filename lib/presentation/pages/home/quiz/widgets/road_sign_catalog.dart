import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:cdl_pro/core/constants/app_logos.dart';
import 'package:cdl_pro/core/themes/study_theme.dart';
import 'package:cdl_pro/core/utils/cdl_pro_loader.dart';
import 'package:cdl_pro/core/utils/study_action.dart';
import 'package:cdl_pro/domain/models/road_sign_model.dart';
import 'package:cdl_pro/generated/locale_keys.g.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

class RoadSignCatalog extends StatelessWidget {
  const RoadSignCatalog({
    super.key,
    required this.signs,
    required this.answers,
    required this.search,
    required this.onSelect,
    required this.onPractice,
  });
  final List<RoadSignModel> signs;
  final Map<String, Map<String, String>> answers;
  final TextEditingController search;
  final ValueChanged<String> onSelect;
  final VoidCallback onPractice;

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final language = context.locale.languageCode;
    final field = Container(
      decoration: colors.panel(radius: 16),
      child: TextField(
        controller: search,
        textInputAction: TextInputAction.search,
        style: TextStyle(color: colors.text, fontSize: 16),
        decoration: InputDecoration(
          hintText: context.tr(LocaleKeys.searchSigns),
          hintStyle: TextStyle(color: colors.muted),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          filled: false,
          prefixIcon: Center(
            widthFactor: 1,
            heightFactor: 1,
            child: StudyIcon(AppLogos.search, colors.muted, size: 21),
          ),
          suffixIcon:
              search.text.isEmpty
                  ? null
                  : StudyAction(
                    label: MaterialLocalizations.of(context).clearButtonTooltip,
                    onTap: search.clear,
                    child: Center(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: StudyIcon(AppLogos.close, colors.muted, size: 20),
                    ),
                  ),
        ),
      ),
    );
    final practice = StudyPrimaryButton(
      title: context.tr(LocaleKeys.practiceSigns),
      onTap: onPractice,
      trailing: const StudyIcon(
        AppLogos.arrowRight,
        StudyTheme.buttonText,
        size: 21,
      ),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final pin = box.maxHeight > MediaQuery.textScalerOf(context).scale(270);
        return Column(
          children: [
            if (pin)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: field,
              ),
            Expanded(
              child: CustomScrollView(
                key: const PageStorageKey('roadSignCatalog'),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  if (!pin)
                    SliverPadding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      sliver: SliverToBoxAdapter(child: field),
                    ),
                  SliverPadding(
                    padding: const EdgeInsets.all(16),
                    sliver: SliverToBoxAdapter(
                      child: Text(
                        signs.isEmpty
                            ? context.tr(LocaleKeys.noSigns)
                            : context.tr(
                              LocaleKeys.catalogAvailable,
                              args: ['${signs.length}'],
                            ),
                        style: TextStyle(color: colors.muted, fontSize: 15),
                      ),
                    ),
                  ),
                  if (!pin)
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      sliver: SliverToBoxAdapter(child: practice),
                    ),
                  SliverPadding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    sliver: SliverList.builder(
                      itemCount: signs.length,
                      itemBuilder: (context, i) {
                        final sign = signs[i];
                        final quiz = sign.quiz[language] ?? sign.quiz['en'];
                        final answer = sign.displayLetter(
                          answers[sign.id]?[language],
                        );
                        final correct = answer == quiz?.correctAnswer;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: StudyAction(
                            onTap: () => onSelect(sign.id),
                            decoration: colors.panel(radius: 18),
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  RoadSignImage(sign: sign, size: 52),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      quiz?.signName ?? sign.id,
                                      style: TextStyle(
                                        inherit: false,
                                        color: colors.text,
                                        fontSize: 17,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  if (answer != null)
                                    Semantics(
                                      label: context.tr(
                                        correct
                                            ? LocaleKeys.answerCorrect
                                            : LocaleKeys.answerIncorrect,
                                      ),
                                      child: StudyIcon(
                                        correct
                                            ? AppLogos.correct
                                            : AppLogos.wrong,
                                        correct ? colors.success : colors.error,
                                        size: 22,
                                      ),
                                    ),
                                  StudyIcon(
                                    AppLogos.chevron,
                                    colors.muted,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
            if (pin)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: practice,
              ),
          ],
        );
      },
    );
  }
}

class RoadSignDetail extends StatelessWidget {
  const RoadSignDetail({
    super.key,
    required this.sign,
    required this.onNext,
    required this.onBack,
  });
  final RoadSignModel sign;
  final VoidCallback? onNext;
  final VoidCallback onBack;
  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final quiz = sign.quiz[context.locale.languageCode] ?? sign.quiz['en'];
    return ListView(
      key: ValueKey(sign.id),
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          decoration: colors.panel(gradient: colors.hero),
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              RoadSignImage(sign: sign, size: 176),
              const SizedBox(height: 16),
              Text(
                quiz?.signName ?? sign.id,
                textAlign: TextAlign.center,
                style: TextStyle(
                  inherit: false,
                  color: colors.text,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(
          quiz?.explanation ?? context.tr(LocaleKeys.signsError),
          style: TextStyle(
            inherit: false,
            color: colors.text,
            height: 1.45,
            fontSize: 17,
          ),
        ),
        const SizedBox(height: 24),
        StudyPrimaryButton(
          title: context.tr(
            onNext == null ? LocaleKeys.listOfSigns : LocaleKeys.nextSign,
          ),
          onTap: onNext ?? onBack,
        ),
      ],
    );
  }
}

class RoadSignImage extends StatelessWidget {
  const RoadSignImage({super.key, required this.sign, required this.size});
  final RoadSignModel sign;
  final double size;
  // Resolve by exact URL so later Firestore edits can replace a bundled image.
  static final _assets = rootBundle
      .loadString('assets/road_signs/index.json')
      .then((data) => Map<String, String>.from(jsonDecode(data)));

  @override
  Widget build(BuildContext context) {
    final colors = StudyTheme.of(context);
    final placeholder = Center(
      child: StudyIcon(AppLogos.roadSigns, colors.accent, size: 32),
    );
    if (sign.imageUrl.isEmpty) {
      return SizedBox.square(dimension: size, child: placeholder);
    }
    return SizedBox.square(
      dimension: size,
      child: FutureBuilder<Map<String, String>>(
        future: _assets,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CdlProLoader(size: 32));
          }
          Widget picture(String url) {
            Widget remote() => Image.network(
              url,
              fit: BoxFit.contain,
              excludeFromSemantics: true,
              errorBuilder: (_, __, ___) => placeholder,
              frameBuilder: CdlProLoader.imageFrame,
            );
            final local = snapshot.data?[url];
            return local == null
                ? remote()
                : Image.asset(
                  local,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                  errorBuilder: (_, __, ___) => remote(),
                );
          }

          final upper = sign.upperImageUrl;
          if (upper == null) return picture(sign.imageUrl);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(flex: 5, child: picture(upper)),
              const SizedBox(height: 3),
              Expanded(flex: 4, child: picture(sign.imageUrl)),
            ],
          );
        },
      ),
    );
  }
}
