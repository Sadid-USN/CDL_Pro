import 'package:cdl_pro/core/utils/diagnostics.dart';
import 'package:cdl_pro/core/utils/enums.dart';
import 'package:cdl_pro/data/impl/policy_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

typedef PolicyState = ({LoadingStatus status, PolicyDocument? document});

class PolicyCubit extends Cubit<PolicyState> {
  PolicyCubit(this.load)
    : super((status: LoadingStatus.loading, document: null));
  final Future<PolicyDocument?> Function() load;
  Future<void> open() async {
    emit((status: LoadingStatus.loading, document: null));
    try {
      final document = await load();
      if (!isClosed) {
        emit((status: LoadingStatus.completed, document: document));
      }
    } catch (error) {
      reportFailure('Load legal document', error);
      if (!isClosed) emit((status: LoadingStatus.error, document: null));
    }
  }
}
