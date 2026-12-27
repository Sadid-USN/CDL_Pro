import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/domain/repositories/quiz_progress_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum GuestTransfer { hidden, offer, transferring, done, conflict, failed }

class GuestTransferCubit extends Cubit<GuestTransfer> {
  GuestTransferCubit(this.repository, this.uid)
    : super(
        repository.hasGuestProgress
            ? GuestTransfer.offer
            : GuestTransfer.hidden,
      );
  final QuizProgressRepository repository;
  final String uid;

  void dismiss() {
    if (state != GuestTransfer.transferring) emit(GuestTransfer.hidden);
  }

  Future<void> accept() async {
    if (state != GuestTransfer.offer && state != GuestTransfer.failed) return;
    emit(GuestTransfer.transferring);
    try {
      final conflicts = await repository.transferGuestProgress(uid);
      if (!isClosed) {
        emit(conflicts == 0 ? GuestTransfer.done : GuestTransfer.conflict);
      }
    } catch (error) {
      reportFailure('Transfer guest progress', error);
      if (!isClosed) emit(GuestTransfer.failed);
    }
  }
}
