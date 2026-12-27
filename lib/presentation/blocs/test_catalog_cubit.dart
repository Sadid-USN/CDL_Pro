import 'dart:async';

import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/domain/models/tests_data_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef CatalogSnapshot = ({TestsDataModel? model, bool cached});

sealed class CatalogState {
  const CatalogState();
}

final class CatalogLoading extends CatalogState {
  const CatalogLoading();
}

final class CatalogFailed extends CatalogState {
  const CatalogFailed();
}

final class CatalogReady extends CatalogState {
  const CatalogReady(this.data);
  final CatalogSnapshot data;
}

class TestCatalogCubit extends Cubit<CatalogState> {
  TestCatalogCubit(this._source, {this.fallback})
    : super(const CatalogLoading()) {
    _listen();
  }

  final Stream<CatalogSnapshot> Function() _source;
  final Future<TestsDataModel> Function()? fallback;
  int _generation = 0;
  late StreamSubscription<CatalogSnapshot> _subscription;

  void retry() {
    if (state is CatalogLoading || isClosed) return;
    if (state case CatalogReady(:final data) when data.model != null) {
      // Refresh in place. Only a language switch must discard the current model.
      unawaited(_subscription.cancel());
      _listen(refresh: true);
      return;
    }
    restart();
  }

  void restart() {
    unawaited(_subscription.cancel());
    emit(const CatalogLoading());
    _listen();
  }

  void _listen({bool refresh = false}) {
    final generation = ++_generation;
    bool active() => !isClosed && _generation == generation;
    final load = refresh ? null : fallback;
    var pending = load != null;
    var failed = false;
    _subscription = _source().listen(
      (snapshot) {
        if (!active()) return;
        if (snapshot.cached &&
            snapshot.model == null &&
            (refresh || load != null)) {
          return;
        }
        emit(CatalogReady(snapshot));
      },
      onError: (Object error) {
        if (!active()) return;
        reportFailure('Load test catalog', error);
        failed = true;
        if (state case CatalogReady(:final data) when data.model != null) {
          emit(CatalogReady((model: data.model, cached: true)));
        } else if (!pending) {
          emit(const CatalogFailed());
        }
      },
    );
    if (load == null) return;
    unawaited(
      Future.sync(load).then(
        (model) {
          pending = false;
          if (active() && state is CatalogLoading) {
            emit(CatalogReady((model: model, cached: true)));
          }
        },
        onError: (Object error) {
          pending = false;
          if (!active()) return;
          reportFailure('Read offline catalog', error);
          if (failed && state is CatalogLoading) emit(const CatalogFailed());
        },
      ),
    );
  }

  @override
  Future<void> close() async {
    _generation++;
    await _subscription.cancel();
    return super.close();
  }
}

enum CatalogView { categories, blocks, questions }

typedef CatalogSelection = ({String category, int? block});

class CatalogNavigation extends Cubit<CatalogSelection?> {
  CatalogNavigation() : super(null);

  CatalogView get view => switch (state) {
    null => CatalogView.categories,
    (category: _, block: null) => CatalogView.blocks,
    _ => CatalogView.questions,
  };

  void open(String category) => emit((category: category, block: null));

  void selectBlock(int index) {
    final category = state?.category;
    if (category != null) emit((category: category, block: index));
  }

  bool back() {
    final selected = state;
    if (selected == null) return false;
    if (selected.block == null) {
      emit(null);
    } else {
      open(selected.category);
    }
    return true;
  }
}
