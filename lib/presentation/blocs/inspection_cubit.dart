import 'dart:async';
import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/data/impl/study_catalog_repository.dart';
import 'package:cdl_pro/domain/models/pre_trip_inspection_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef InspectionSnapshot = ({List<PreTripChapter> chapters, bool cached});

enum InspectionView { home, sections, material }

class InspectionState {
  const InspectionState({
    this.view = InspectionView.home,
    this.chapters = const [],
    this.selected,
    this.cached = false,
    this.loading = false,
    this.failed = false,
  });
  final InspectionView view;
  final List<PreTripChapter> chapters;
  final PreTripChapter? selected;
  final bool cached, loading, failed;
}

class InspectionCubit extends Cubit<InspectionState> {
  InspectionCubit(
    this.source, {
    this.fallback = StudyCatalogRepository.bundledInspection,
  }) : super(const InspectionState());
  final Stream<InspectionSnapshot> Function() source;
  final Future<List<PreTripChapter>> Function() fallback;
  StreamSubscription<InspectionSnapshot>? _subscription;
  int _generation = 0;

  void open() {
    final generation = ++_generation;
    unawaited(_subscription?.cancel());
    bool active() => !isClosed && generation == _generation;
    final initial = state.chapters.isEmpty;
    if (initial) {
      emit(const InspectionState(view: InspectionView.sections, loading: true));
    }
    var pending = initial;
    var failed = false;
    void fail(Object error) {
      if (!active()) return;
      reportFailure('Read inspection materials', error);
      failed = true;
      if (!pending || state.chapters.isNotEmpty) {
        _show(state.chapters, cached: true, failed: true);
      }
    }

    try {
      _subscription = source().listen((data) {
        if (!active() || data.cached && data.chapters.isEmpty) return;
        _show(data.chapters, cached: data.cached);
      }, onError: fail);
    } catch (error) {
      fail(error);
    }
    if (!initial) return;
    unawaited(
      Future.sync(fallback).then(
        (chapters) {
          pending = false;
          if (active() && state.loading) {
            _show(chapters, cached: true, failed: failed);
          }
        },
        onError: (Object error) {
          pending = false;
          if (!active()) return;
          reportFailure('Read bundled inspection', error);
          if (state.loading) _show(const [], cached: false, failed: true);
        },
      ),
    );
  }

  void _show(
    List<PreTripChapter> chapters, {
    required bool cached,
    bool failed = false,
  }) {
    final id = state.selected?.chapterId;
    _display(chapters, id, cached, failed);
  }

  void _display(
    List<PreTripChapter> chapters,
    int? id,
    bool cached,
    bool failed,
  ) {
    final selected = chapters.where((c) => c.chapterId == id).firstOrNull;
    emit(
      InspectionState(
        view:
            selected == null
                ? InspectionView.sections
                : InspectionView.material,
        chapters: chapters,
        selected: selected,
        cached: cached,
        failed: failed,
      ),
    );
  }

  void select(int? id) =>
      _display(state.chapters, id, state.cached, state.failed);

  void back() {
    if (state.selected != null) {
      select(null);
      return;
    }
    _generation++;
    unawaited(_subscription?.cancel());
    _subscription = null;
    emit(const InspectionState());
  }

  @override
  Future<void> close() async {
    _generation++;
    await _subscription?.cancel();
    return super.close();
  }
}
