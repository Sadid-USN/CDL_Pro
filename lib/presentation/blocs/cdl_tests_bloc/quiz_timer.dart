import 'dart:async';

class QuizTimer {
  final _ticks = StreamController<Duration>.broadcast();
  Timer? _timer;
  Duration _elapsed = Duration.zero;
  Duration get elapsed => _elapsed;
  Stream<Duration> get stream => _ticks.stream;

  void start() {
    _timer ??= Timer.periodic(const Duration(seconds: 1), (_) {
      restore(_elapsed + const Duration(seconds: 1));
    });
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  void restore(Duration value) {
    _elapsed = value;
    _ticks.add(value);
  }

  void restart() {
    stop();
    restore(Duration.zero);
    start();
  }

  Future<void> close() {
    stop();
    return _ticks.close();
  }
}
