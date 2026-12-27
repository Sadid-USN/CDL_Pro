import 'dart:convert';
import 'package:cdl_pro/domain/models/models.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'abstract_road_sign_event.dart';
import 'abstract_road_sign_state.dart';

class RoadSignBloc extends Bloc<AbstractRoadSignEvent, RoadSignState> {
  static const _prefsKey = 'road_sign_answers';
  static const _indexKey = 'road_sign_current_index';
  static const _modeKey = 'road_sign_mode';
  final SharedPreferences prefs;

  RoadSignBloc(this.prefs, List<RoadSignModel> signs)
    : super(RoadSignState(signs: signs, currentIndex: 0)) {
    on<LoadRoadSignsEvent>((event, emit) {
      final last = event.signs.length - 1;
      emit(
        state.copyWith(
          signs: event.signs,
          currentIndex: last < 0 ? 0 : state.currentIndex.clamp(0, last),
        ),
      );
    });
    on<SelectSignOption>((event, emit) {
      if (state.signs.isEmpty || state.completed) return;
      final sign = state.signs[state.currentIndex];
      if (sign.id != event.signId ||
          state.userAnswers[sign.id]?[event.language] != null ||
          !(sign.quiz[event.language]?.options.containsKey(event.letter) ??
              false)) {
        return;
      }
      emit(state.copyWith(pending: event.letter));
    });
    on<AnswerRoadSignQuestionEvent>((event, emit) async {
      if (state.signs.isEmpty || state.pending != event.selectedOption) return;
      final sign = state.signs[state.currentIndex];
      if (sign.id != event.signId ||
          state.userAnswers[sign.id]?[event.language] != null ||
          !(sign.quiz[event.language]?.options.containsKey(
                event.selectedOption,
              ) ??
              false)) {
        return;
      }

      final answers = Map<String, Map<String, String>>.from(state.userAnswers);
      answers[event.signId] = Map<String, String>.from(
        answers[event.signId] ?? {},
      );
      answers[event.signId]![event.language] =
          sign.optionIds[event.selectedOption] ?? event.selectedOption;

      emit(state.copyWith(userAnswers: answers));
      await _saveAnswers(answers);
    });

    on<ToggleModeEvent>((event, emit) async {
      emit(state.copyWith(isQuizMode: event.isQuizMode));
      await prefs.setBool(_modeKey, event.isQuizMode);
    });

    on<NextSignEvent>((event, emit) async {
      if (state.signs.isEmpty ||
          state.signs[state.currentIndex].id != event.signId ||
          state.userAnswers[event.signId]?[event.language] == null) {
        return;
      }
      var next = state.currentIndex + 1;
      if (next == state.signs.length) {
        next = state.signs.indexWhere(
          (s) => state.userAnswers[s.id]?[event.language] == null,
        );
        if (next < 0) {
          emit(state.copyWith(completed: true));
          return;
        }
      }
      emit(state.copyWith(currentIndex: next));
      await prefs.setInt(_indexKey, next);
    });
    on<PreviousSignEvent>((event, emit) async {
      if (state.currentIndex > 0) {
        final newIndex = state.currentIndex - 1;
        emit(state.copyWith(currentIndex: newIndex));
        await prefs.setInt(_indexKey, newIndex); // сохраняем текущий индекс
      }
    });

    on<LoadSavedAnswersEvent>((event, emit) async {
      final savedAnswers = _loadAnswers() ?? {};
      final savedIndex = prefs.getInt(_indexKey) ?? 0;
      final savedMode = prefs.getBool(_modeKey) ?? false;

      emit(
        state.copyWith(
          userAnswers: savedAnswers,
          currentIndex:
              state.signs.isEmpty
                  ? 0
                  : savedIndex.clamp(0, state.signs.length - 1),
          isQuizMode: savedMode,
        ),
      );
    });

    on<ResetQuizEvent>((event, emit) async {
      emit(state.copyWith(userAnswers: {}, currentIndex: 0));
      await _clearAnswers();
      await prefs.remove(_indexKey); // сброс индекса
    });
  }

  Future<void> _saveAnswers(Map<String, Map<String, String>> answers) async {
    await prefs.setString(_prefsKey, jsonEncode(answers));
  }

  Map<String, Map<String, String>>? _loadAnswers() {
    final jsonString = prefs.getString(_prefsKey);
    if (jsonString == null) return null;

    final Map<String, dynamic> map = jsonDecode(jsonString);
    return map.map(
      (key, value) => MapEntry(
        key,
        (value as Map<String, dynamic>).map(
          (k, v) => MapEntry(k, v.toString()),
        ),
      ),
    );
  }

  Future<void> _clearAnswers() async {
    await prefs.remove(_prefsKey);
  }
}
