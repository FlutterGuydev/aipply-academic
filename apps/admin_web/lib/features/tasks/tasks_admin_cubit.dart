import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

final class TasksAdminState {
  const TasksAdminState({
    this.loading = true,
    this.failure,
    this.overview,
    this.tab = AdminTaskTab.all,
    this.filter = const AdminTaskFilter(),
  });

  final bool loading;
  final Failure? failure;
  final TaskOverview? overview;
  final AdminTaskTab tab;
  final AdminTaskFilter filter;

  /// Tanlangan filialdagi hamma vazifalar (kartalar va tab raqamlari).
  AdminTaskFilter get branchOnly => AdminTaskFilter(branchId: filter.branchId);

  List<TaskRow> get visible => overview?.of(tab, filter) ?? const [];

  TasksAdminState copyWith({
    bool? loading,
    Failure? Function()? failure,
    TaskOverview? overview,
    AdminTaskTab? tab,
    AdminTaskFilter? filter,
  }) => TasksAdminState(
    loading: loading ?? this.loading,
    failure: failure != null ? failure() : this.failure,
    overview: overview ?? this.overview,
    tab: tab ?? this.tab,
    filter: filter ?? this.filter,
  );
}

/// Admin vazifalar ro'yxati: tablar, qidiruv, ustoz va filial filtri.
class TasksAdminCubit extends Cubit<TasksAdminState> {
  TasksAdminCubit(this._get, {String? branchId})
    : super(TasksAdminState(filter: AdminTaskFilter(branchId: branchId)));

  final GetTaskOverview _get;

  /// [silent] — amaldan keyin: eski ro'yxat ekranda qoladi.
  Future<void> load({bool silent = false}) async {
    if (!silent) emit(state.copyWith(loading: true, failure: () => null));
    final r = await _get();
    if (isClosed) return;
    emit(
      r.fold(
        (f) => state.copyWith(loading: false, failure: () => f),
        (o) => state.copyWith(loading: false, failure: () => null, overview: o),
      ),
    );
  }

  void setTab(AdminTaskTab tab) => emit(state.copyWith(tab: tab));

  void setQuery(String q) =>
      emit(state.copyWith(filter: state.filter.copyWith(query: q)));

  void setAssignee(String? id) =>
      emit(state.copyWith(filter: state.filter.copyWith(assigneeId: () => id)));

  void setBranch(String? id) => emit(
    state.copyWith(
      filter: state.filter.copyWith(branchId: () => id, assigneeId: () => null),
    ),
  );
}
