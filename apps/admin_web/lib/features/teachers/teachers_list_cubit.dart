import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

final class TeachersListState {
  const TeachersListState({
    this.loading = true,
    this.failure,
    this.all = const [],
    this.filter = const TeacherFilter(),
    this.page = 0,
  });

  final bool loading;
  final Failure? failure;

  /// Filial bo'yicha emas, hamma ustozlar.
  final List<TeacherSummary> all;
  final TeacherFilter filter;
  final int page;

  static const pageSize = 9;

  /// Tanlangan filialdagi ustozlar (sarlavhadagi sonlar shulardan).
  List<TeacherSummary> get inBranch =>
      TeacherFilter(branchId: filter.branchId).apply(all);

  List<TeacherSummary> get filtered => filter.apply(all);

  List<TeacherSummary> get pageItems =>
      filtered.skip(page * pageSize).take(pageSize).toList();

  int get pageCount => (filtered.length / pageSize).ceil();
  bool get hasPrev => page > 0;
  bool get hasNext => page + 1 < pageCount;

  TeachersListState copyWith({
    bool? loading,
    Failure? Function()? failure,
    List<TeacherSummary>? all,
    TeacherFilter? filter,
    int? page,
  }) => TeachersListState(
    loading: loading ?? this.loading,
    failure: failure != null ? failure() : this.failure,
    all: all ?? this.all,
    filter: filter ?? this.filter,
    page: page ?? this.page,
  );
}

/// Ustozlar ro'yxati: qidiruv, filtrlar, sahifalash. Filtr qoidalari domain'da
/// ([TeacherFilter]); bu yerda faqat ekran holati.
class TeachersListCubit extends Cubit<TeachersListState> {
  TeachersListCubit(this._get, {String? branchId})
    : super(TeachersListState(filter: TeacherFilter(branchId: branchId)));

  final GetTeachers _get;

  Future<void> load() async {
    emit(state.copyWith(loading: true, failure: () => null));
    final r = await _get();
    if (isClosed) return;
    emit(
      r.fold(
        (f) => state.copyWith(loading: false, failure: () => f),
        (list) => state.copyWith(loading: false, all: list),
      ),
    );
  }

  /// Har qanday filtr o'zgarishi birinchi sahifaga qaytaradi.
  void setFilter(TeacherFilter filter) =>
      emit(state.copyWith(filter: filter, page: 0));

  void setQuery(String q) => setFilter(state.filter.copyWith(query: q));

  void setBranch(String? branchId) =>
      setFilter(state.filter.copyWith(branchId: () => branchId));

  void clearFilters() => setFilter(state.filter.cleared());

  void nextPage() {
    if (state.hasNext) emit(state.copyWith(page: state.page + 1));
  }

  void prevPage() {
    if (state.hasPrev) emit(state.copyWith(page: state.page - 1));
  }
}
