import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

enum KpiTab { results, weights, appeals }

final class KpiState {
  const KpiState({
    this.loading = true,
    this.failure,
    this.overview,
    this.settings,
    this.appeals = const [],
    this.tab = KpiTab.results,
    this.branchId,
    this.monthLoading = false,
  });

  final bool loading;
  final Failure? failure;
  final KpiOverview? overview;
  final KpiSettings? settings;
  final List<KpiAppeal> appeals;
  final KpiTab tab;
  final String? branchId;

  /// Boshqa oy yuklanmoqda (jadval eski ma'lumot bilan qoladi).
  final bool monthLoading;

  int get openAppeals => appeals.where((a) => a.isOpen).length;

  KpiState copyWith({
    bool? loading,
    Failure? Function()? failure,
    KpiOverview? overview,
    KpiSettings? settings,
    List<KpiAppeal>? appeals,
    KpiTab? tab,
    String? Function()? branchId,
    bool? monthLoading,
  }) => KpiState(
    loading: loading ?? this.loading,
    failure: failure != null ? failure() : this.failure,
    overview: overview ?? this.overview,
    settings: settings ?? this.settings,
    appeals: appeals ?? this.appeals,
    tab: tab ?? this.tab,
    branchId: branchId != null ? branchId() : this.branchId,
    monthLoading: monthLoading ?? this.monthLoading,
  );
}

/// KPI sahifasi: oy natijalari, vaznlar sozlamasi va e'tirozlar.
class KpiCubit extends Cubit<KpiState> {
  KpiCubit(this._overview, this._settings, this._appeals, {String? branchId})
    : super(KpiState(branchId: branchId));

  final GetKpiOverview _overview;
  final GetKpiSettings _settings;
  final GetKpiAppeals _appeals;

  Future<void> load({bool silent = false}) async {
    if (!silent) emit(state.copyWith(loading: true, failure: () => null));
    final month = state.overview?.selected.month;
    final (o, s, a) = await (
      _overview(month: month),
      _settings(),
      _appeals(),
    ).wait;
    if (isClosed) return;
    final failure = o.failureOrNull ?? s.failureOrNull ?? a.failureOrNull;
    if (failure != null) {
      emit(state.copyWith(loading: false, failure: () => failure));
      return;
    }
    emit(
      state.copyWith(
        loading: false,
        failure: () => null,
        overview: o.valueOrNull,
        settings: s.valueOrNull,
        appeals: a.valueOrNull,
      ),
    );
  }

  /// Oldingi (-1) yoki keyingi (+1) yakunlangan oy.
  Future<void> shiftMonth(int delta) async {
    final o = state.overview;
    if (o == null) return;
    final i = o.months.indexOf(o.selected.month) + delta;
    if (i < 0 || i >= o.months.length) return;
    emit(state.copyWith(monthLoading: true));
    final r = await _overview(month: o.months[i]);
    if (isClosed) return;
    emit(
      r.fold(
        (f) => state.copyWith(monthLoading: false, failure: () => f),
        (v) => state.copyWith(monthLoading: false, overview: v),
      ),
    );
  }

  void setTab(KpiTab tab) => emit(state.copyWith(tab: tab));

  void setBranch(String? id) => emit(state.copyWith(branchId: () => id));
}
