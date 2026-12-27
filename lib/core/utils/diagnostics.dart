import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:get_it/get_it.dart';
import 'package:talker_bloc_logger/talker_bloc_logger.dart';
import 'package:talker_flutter/talker_flutter.dart';

TalkerSettings diagnosticSettings({required bool debug}) => TalkerSettings(
  enabled: debug,
  useHistory: debug,
  useConsoleLogs: debug,
  maxHistoryItems: 100,
);

/// Pass only a constant operation name. Exceptions can contain request data.
void reportFailure(String operation, Object error) {
  if (!kDebugMode || !GetIt.I.isRegistered<Talker>()) return;
  GetIt.I<Talker>().error('$operation (${error.runtimeType})');
}

class AppBlocObserver extends TalkerBlocObserver {
  final Talker _logger;

  AppBlocObserver(Talker logger)
    : _logger = logger,
      super(
        talker: logger,
        settings: const TalkerBlocLoggerSettings(
          enabled: kDebugMode,
          // Built-in log entries retain the original event and state objects.
          printEvents: false,
          printTransitions: false,
          printEventFullData: false,
          printStateFullData: false,
        ),
      );

  @override
  void onEvent(Bloc bloc, Object? event) {
    super.onEvent(bloc, event);
    if (kDebugMode) {
      _logger.debug('${bloc.runtimeType} received ${event.runtimeType}');
    }
  }

  @override
  void onError(BlocBase bloc, Object error, StackTrace stackTrace) {
    // The default observer forwards the entire exception even with events off.
    super.onError(bloc, error.runtimeType.toString(), StackTrace.empty);
  }
}
