import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum QualityTab { queue, results, appeals }

final class QualityState {
  const QualityState({
    this.loading = true,
    this.failure,
    this.board,
    this.tab = QualityTab.queue,
    this.branchId,
  });

  final bool loading;
  final Failure? failure;
  final ObservationBoard? board;
  final QualityTab tab;
  final String? branchId;

  QualityState copyWith({
    bool? loading,
    Failure? Function()? failure,
    ObservationBoard? board,
    QualityTab? tab,
    String? Function()? branchId,
  }) => QualityState(
    loading: loading ?? this.loading,
    failure: failure != null ? failure() : this.failure,
    board: board ?? this.board,
    tab: tab ?? this.tab,
    branchId: branchId != null ? branchId() : this.branchId,
  );
}

/// Sifat nazorati: navbat, natijalar, e'tirozlar.
class QualityCubit extends Cubit<QualityState> {
  QualityCubit(this._get, {String? branchId})
    : super(QualityState(branchId: branchId));

  final GetObservationBoard _get;

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(state.copyWith(loading: true, failure: () => null));
    final r = await _get();
    if (isClosed) return;
    emit(
      r.fold(
        (f) => state.copyWith(loading: false, failure: () => f),
        (b) => state.copyWith(loading: false, failure: () => null, board: b),
      ),
    );
  }

  void setTab(QualityTab tab) => emit(state.copyWith(tab: tab));

  void setBranch(String? id) => emit(state.copyWith(branchId: () => id));
}
