import 'package:cdl_pro/core/utils/version_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class UpdateCubit extends Cubit<String?> {
  UpdateCubit(this._service) : super(null);

  final VersionService _service;
  static const checkInterval = Duration(hours: 12);
  DateTime? _checked;
  bool _checking = false;
  bool _showing = false;

  Future<void> check() async {
    if (_checking || _showing) return;
    final last = _checked;
    final now = DateTime.now();
    if (last != null &&
        !now.isBefore(last) &&
        now.difference(last) < checkInterval) {
      return;
    }
    _checking = true;
    try {
      final version = await _service.availableUpdate();
      _checked = now;
      if (!isClosed) emit(version);
    } finally {
      _checking = false;
    }
  }

  Future<void> present(Future<void> Function(String) show) async {
    final version = state;
    if (version == null || _showing) return;
    _showing = true;
    emit(null);
    try {
      await show(version);
      await _service.remindLater(version);
    } finally {
      _showing = false;
    }
  }

  Future<bool> openStore() => _service.openStore();
}
