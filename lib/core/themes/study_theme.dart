import 'package:flutter/material.dart';

@immutable
class StudyTheme extends ThemeExtension<StudyTheme> {
  const StudyTheme._(
    this.background,
    this.surface,
    this.outline,
    this.text,
    this.muted,
    this.accent,
    this.heroStart,
    this.heroEnd,
    this.success,
    this.error,
    this.selection,
  );
  final Color background,
      surface,
      outline,
      text,
      muted,
      accent,
      heroStart,
      heroEnd,
      success,
      error,
      selection;

  static const dark = StudyTheme._(
    Color(0xff11121d),
    Color(0xff212332),
    Color(0xff393c51),
    Color(0xfff2f1f8),
    Color(0xffb4b6ca),
    Color(0xfff5b36d),
    Color(0xff35324d),
    Color(0xff242034),
    Color(0xff77d9ae),
    Color(0xfff3a0a9),
    Color(0xffedda72),
  );
  static const light = StudyTheme._(
    Color(0xfff5f4f7),
    Colors.white,
    Color(0xffdedce5),
    Color(0xff202234),
    Color(0xff58596c),
    Color(0xff96420e),
    Color(0xffffead9),
    Color(0xffeae5f5),
    Color(0xff116344),
    Color(0xff993f50),
    Color(0xffe5ca48),
  );
  static const buttonText = Color(0xff241c28);
  static const action = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xffffcb94), Color(0xfff4a16e), Color(0xfff38387)],
  );
  static StudyTheme of(BuildContext context) =>
      Theme.of(context).extension<StudyTheme>()!;
  LinearGradient get card => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color.lerp(surface, outline, .29)!, surface],
  );
  LinearGradient get hero => LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [heroStart, heroEnd],
  );
  BoxDecoration panel({
    double radius = 18,
    Gradient? gradient,
    bool highlighted = false,
  }) => BoxDecoration(
    gradient: highlighted ? null : gradient ?? card,
    color: highlighted ? accent.withValues(alpha: .13) : null,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: highlighted ? accent.withValues(alpha: .22) : outline,
    ),
  );
  @override
  StudyTheme copyWith({
    Color? background,
    Color? surface,
    Color? outline,
    Color? text,
    Color? muted,
    Color? accent,
    Color? heroStart,
    Color? heroEnd,
    Color? success,
    Color? error,
    Color? selection,
  }) => StudyTheme._(
    background ?? this.background,
    surface ?? this.surface,
    outline ?? this.outline,
    text ?? this.text,
    muted ?? this.muted,
    accent ?? this.accent,
    heroStart ?? this.heroStart,
    heroEnd ?? this.heroEnd,
    success ?? this.success,
    error ?? this.error,
    selection ?? this.selection,
  );
  @override
  StudyTheme lerp(StudyTheme? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return StudyTheme._(
      mix(background, other.background),
      mix(surface, other.surface),
      mix(outline, other.outline),
      mix(text, other.text),
      mix(muted, other.muted),
      mix(accent, other.accent),
      mix(heroStart, other.heroStart),
      mix(heroEnd, other.heroEnd),
      mix(success, other.success),
      mix(error, other.error),
      mix(selection, other.selection),
    );
  }
}
