import 'dart:async';

import 'package:domain/domain.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

sealed class DashboardState {
  const DashboardState();
}

final class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

final class DashboardLoaded extends DashboardState {
  const DashboardLoaded(this.data, this.now);
  final AdminDashboard data;
  final DateTime now;
}

final class DashboardFailed extends DashboardState {
  const DashboardFailed(this.failure);
  final Failure failure;
}

class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(this._get, this._clock) : super(const DashboardLoading());

  final GetAdminDashboard _get;
  final Clock _clock;
  Timer? _timer;
  String? _branchId;

  /// Filial o'zgarsa — to'liq qayta yuklash; taymer esa jimgina yangilaydi.
  Future<void> load({String? branchId, bool silent = false}) async {
    _branchId = branchId;
    if (!silent) emit(const DashboardLoading());
    _timer ??= Timer.periodic(
      GetAdminDashboard.refreshInterval,
      (_) => load(branchId: _branchId, silent: true),
    );
    final r = await _get(branchId: branchId);
    if (isClosed) return;
    // Jim yangilanishda xato bo'lsa — eski ma'lumot ekranda qoladi.
    if (silent && r.failureOrNull != null && state is DashboardLoaded) return;
    emit(r.fold(DashboardFailed.new, (d) => DashboardLoaded(d, _clock.now())));
  }

  Future<void> retry() => load(branchId: _branchId);

  @override
  Future<void> close() {
    _timer?.cancel();
    return super.close();
  }
}
