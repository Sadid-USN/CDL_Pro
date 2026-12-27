import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'onboarding_state.dart';

class OnboardingCubit extends Cubit<OnboardingState> {
  final SharedPreferences prefs;

  OnboardingCubit({required this.prefs}) : super(OnboardingLoading());

  Future<void> checkOnboarding() async {
    try {
      final done = prefs.getBool('onboarding_done') ?? false;
      if (done) {
        emit(OnboardingCompleted());
      } else {
        emit(OnboardingRequired());
      }
    } catch (e) {
      reportFailure('Read onboarding preference', e);
      emit(OnboardingRequired());
    }
  }

  bool _saving = false;

  Future<void> completeOnboarding() async {
    if (_saving || state is OnboardingCompleted) return;
    _saving = true;
    try {
      if (!await prefs.setBool('onboarding_done', true)) {
        throw StateError('Preference write failed');
      }
    } catch (error) {
      reportFailure('Save onboarding preference', error);
    } finally {
      _saving = false;
    }
    if (!isClosed) emit(OnboardingCompleted());
  }

  // Для тестирования/разработки
  Future<void> resetOnboarding() async {
    await prefs.remove('onboarding_done');
    emit(OnboardingRequired());
  }
}
